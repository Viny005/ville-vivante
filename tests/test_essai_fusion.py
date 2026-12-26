import contextlib
import io
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

from tools.essai_fusion import (Depot, IDENTITE, main, nom_lisible, paires, rapport_ordre, rapport_paires,
                                rejouer, trouver_godot)


class Labo(unittest.TestCase):
    """De quoi bâtir un dépôt jetable."""

    def git(self, *args, dans=None):
        env = {**IDENTITE, "PATH": os.environ["PATH"], "HOME": self.tmp.name}
        return subprocess.run(["git", "-c", "commit.gpgsign=false", *args], cwd=dans or self.chemin, env=env,
                              check=True, capture_output=True, text=True).stdout.strip()

    def ecrire(self, fichier, contenu, message):
        (self.chemin / fichier).write_text(contenu, encoding="utf-8")
        self.git("add", fichier)
        self.git("commit", "--quiet", "-m", message)

    def branche(self, nom, depuis, fichier, contenu):
        self.git("checkout", "--quiet", "-b", nom, depuis)
        self.ecrire(fichier, contenu, nom)


class EssaiFusionTests(Labo):
    """Un petit dépôt : deux branches qui se contredisent, et une branche empilée sur une autre."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.chemin = Path(self.tmp.name)
        self.depot = Depot(self.chemin, distant="")
        self.git("init", "--quiet", "--initial-branch", "tronc")
        self.ecrire("jeu.txt", "a\nb\nc\n", "base")
        self.branche("vehicules", "tronc", "jeu.txt", "a\nvéhicules\nc\n")
        self.branche("pluie", "tronc", "jeu.txt", "a\npluie\nc\n")
        self.branche("quartier", "tronc", "quartier.txt", "Bépanda\n")
        # « patrouille » part de « vehicules » et retouche la même ligne : une branche empilée.
        self.branche("patrouille", "vehicules", "jeu.txt", "a\nvéhicules et patrouille\nc\n")
        self.git("checkout", "--quiet", "tronc")

    def tetes(self, *noms):
        return [(n, self.depot.resoudre(n, recuperer=False)) for n in noms]

    def base(self):
        return self.depot.resoudre("tronc", recuperer=False)

    def test_branches_independantes_sans_conflit(self):
        etapes, final = rejouer(self.depot, self.base(), self.tetes("vehicules", "quartier"))
        self.assertEqual([e["conflits"] for e in etapes], [[], []])
        fichiers = self.git("ls-tree", "--name-only", final).splitlines()
        self.assertEqual(sorted(fichiers), ["jeu.txt", "quartier.txt"])

    def test_conflit_arrete_la_suite(self):
        etapes, final = rejouer(self.depot, self.base(), self.tetes("vehicules", "pluie", "quartier"))
        self.assertEqual(etapes[0]["conflits"], [])
        self.assertEqual(etapes[1]["conflits"], ["jeu.txt"])
        self.assertIsNone(etapes[2]["conflits"])
        self.assertIsNone(final)

    def test_conflit_nom_de_fichier_compose_d_espaces(self):
        # Certains systèmes de fichiers (dont Windows) interdisent ce nom.
        try:
            self.branche("espace-base", "tronc", " ", "base\n")
        except OSError as e:
            self.skipTest(f"ce système de fichiers refuse le nom : {e}")
        self.branche("espace-a", "espace-base", " ", "a\n")
        self.branche("espace-b", "espace-base", " ", "b\n")
        etapes, final = rejouer(self.depot, self.depot.resoudre("espace-base", False),
                                self.tetes("espace-a", "espace-b", "quartier"))
        self.assertEqual([e["conflits"] for e in etapes], [[], [" "], None])
        self.assertIsNone(final)
        self.assertEqual(paires(self.depot, self.tetes("espace-a", "espace-b")),
                         [("espace-a", "espace-b", [" "])])

    def test_conflit_sans_liste_ne_peut_pas_creer_un_commit(self):
        faux = SimpleNamespace(returncode=1, stdout="a" * 40 + "\0", stderr="")
        with mock.patch.object(self.depot, "git", return_value=faux):
            with self.assertRaisesRegex(RuntimeError, "conflit signalé sans liste"):
                self.depot.fusionner("a", "b")


    def test_branche_empilee_passe_avec_un_commit_de_fusion(self):
        etapes, final = rejouer(self.depot, self.base(), self.tetes("vehicules", "patrouille"), "merge")
        self.assertEqual([e["conflits"] for e in etapes], [[], []])
        self.assertIn("véhicules et patrouille", self.git("show", f"{final}:jeu.txt"))

    def test_branche_empilee_echoue_par_ecrasement(self):
        # Après écrasement, le tronc ne connaît plus les commits de « vehicules » :
        # la branche empilée semble modifier la même ligne une seconde fois.
        etapes, final = rejouer(self.depot, self.base(), self.tetes("vehicules", "patrouille"), "squash")
        self.assertEqual(etapes[1]["conflits"], ["jeu.txt"])
        self.assertIsNone(final)

    def test_paires(self):
        en_conflit = paires(self.depot, self.tetes("vehicules", "pluie", "quartier"))
        self.assertEqual(en_conflit, [("vehicules", "pluie", ["jeu.txt"])])
        self.assertIn("1 paire(s) en conflit sur 3", rapport_paires(self.tetes("vehicules", "pluie", "quartier"), en_conflit))

    def test_rien_n_est_ecrit_dans_les_branches(self):
        avant = self.git("for-each-ref", "--format=%(refname) %(objectname)")
        rejouer(self.depot, self.base(), self.tetes("vehicules", "pluie", "quartier"))
        rejouer(self.depot, self.base(), self.tetes("vehicules", "patrouille"), "squash")
        self.assertEqual(self.git("for-each-ref", "--format=%(refname) %(objectname)"), avant)
        self.assertEqual(self.git("status", "--porcelain"), "")
        self.assertEqual(self.git("rev-parse", "--abbrev-ref", "HEAD"), "tronc")

    def test_rapport_et_nom_inconnu(self):
        base = self.base()
        etapes, _ = rejouer(self.depot, base, self.tetes("vehicules", "pluie", "quartier"))
        texte = rapport_ordre("tronc", base, etapes, "merge")
        self.assertIn("| 1 | vehicules |", texte)
        self.assertIn("**conflit** sur 1 fichier(s) : `jeu.txt`", texte)
        self.assertIn("non essayée", texte)
        with self.assertRaises(RuntimeError):
            self.depot.resoudre("branche-absente", recuperer=False)

    def test_histoires_sans_lien(self):
        orphelin = self.git("commit-tree", "-m", "seul", self.git("rev-parse", "tronc^{tree}"))
        with self.assertRaisesRegex(RuntimeError, "merge-tree"):
            self.depot.fusionner(self.base(), orphelin)

    def test_code_de_retour_de_merge_tree(self):
        # Un échec de git qui laisse pourtant un arbre sur la sortie n'est pas un résultat.
        faux = SimpleNamespace(returncode=128, stdout="0123abc\0jeu.txt\0", stderr="fatal: cassé")
        with mock.patch.object(self.depot, "git", return_value=faux):
            with self.assertRaisesRegex(RuntimeError, "merge-tree : fatal: cassé"):
                self.depot.fusionner("a", "b")

    def test_nom_lisible(self):
        self.assertEqual([nom_lisible(n) for n in ("5", "#5", "pluie")], ["#5", "#5", "pluie"])


SUITE = '#!/usr/bin/env bash\ncd "$(dirname "${BASH_SOURCE[0]}")/.."\n"${GODOT:-godot}" --version\n'


class DistantTests(Labo):
    """Le même dépôt, envoyé sur un dépôt nu qui sert de distant, puis cloné.

    Pull requests du distant : 5 « vehicules », 6 « pluie », 7 « quartier »,
    8 et 9 qui créent chacune « véhicule.txt ». Une branche s'appelle « 7 ».
    """

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        racine = Path(self.tmp.name)
        self.chemin, self.nu, self.clone = racine / "source", racine / "distant.git", racine / "clone"
        self.chemin.mkdir()
        self.git("init", "--quiet", "--initial-branch", "tronc")
        (self.chemin / "scripts").mkdir()
        self.ecrire("scripts/verifier-ville.sh", SUITE, "suite")
        self.ecrire("jeu.txt", "a\nb\nc\n", "base")
        self.branche("vehicules", "tronc", "jeu.txt", "a\nvéhicules\nc\n")
        self.branche("pluie", "tronc", "jeu.txt", "a\npluie\nc\n")
        self.branche("quartier", "tronc", "quartier.txt", "Bépanda\n")
        self.branche("moto", "tronc", "véhicule.txt", "moto\n")
        self.branche("taxi", "tronc", "véhicule.txt", "taxi\n")
        self.branche("7", "tronc", "sept.txt", "branche au nom de nombre\n")
        self.git("init", "--quiet", "--bare", "--initial-branch", "tronc", str(self.nu))
        self.git("push", "--quiet", str(self.nu), "refs/heads/*:refs/heads/*",
                 *(f"refs/heads/{b}:refs/pull/{n}/head" for n, b in
                   ((5, "vehicules"), (6, "pluie"), (7, "quartier"), (8, "moto"), (9, "taxi"))))
        self.git("clone", "--quiet", str(self.nu), str(self.clone), dans=racine)
        self.depot = Depot(self.clone)
        self.faux = {}
        for nom, code in (("godot-ok", 0), ("godot-ko", 1)):
            self.faux[nom] = racine / nom
            self.faux[nom].write_text(f"#!/bin/sh\nexit {code}\n", encoding="utf-8")
            self.faux[nom].chmod(0o755)

    def sha(self, ref, dans=None):
        return self.git("rev-parse", ref, dans=dans)

    def etat(self):
        """Tout ce que l'outil promet de ne pas toucher dans le clone."""
        return [self.git(*args, dans=self.clone) for args in (
            ("for-each-ref", "--format=%(refname) %(objectname)"), ("worktree", "list"),
            ("symbolic-ref", "HEAD"), ("status", "--porcelain"))]

    def avancer(self, branche, fichier="jeu.txt", contenu="a\nplus loin\nc\n"):
        """Un commit de plus sur le distant, que le clone ne connaît pas."""
        self.git("checkout", "--quiet", branche)
        self.ecrire(fichier, contenu, f"{branche} avance")
        self.git("push", "--quiet", str(self.nu), f"refs/heads/{branche}")
        return self.sha(branche)

    def couper(self):
        self.nu.rename(self.nu.with_name("ailleurs.git"))

    def lancer(self, *argv):
        """Rend (code, sortie, erreurs) de main dans le clone."""
        sortie, erreurs = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(sortie), contextlib.redirect_stderr(erreurs):
            code = main(["--base", "tronc", *argv] if "--paires" not in argv else list(argv), Depot(self.clone))
        return code, sortie.getvalue(), erreurs.getvalue()

    def test_pull_request_par_son_numero(self):
        self.assertIsNone(self.depot.locale("refs/pull/5/head"))
        self.assertEqual(self.depot.resoudre("5"), self.sha("vehicules"))
        self.assertEqual(self.depot.resoudre("#5"), self.sha("vehicules"))
        self.assertEqual(self.depot.resoudre("6"), self.sha("pluie"))

    def test_branche_distante_absente_en_local(self):
        self.branche("tardive", "tronc", "tard.txt", "tard\n")
        self.git("push", "--quiet", str(self.nu), "refs/heads/tardive")
        self.assertIsNone(self.depot.locale("tardive", "origin/tardive"))
        self.assertEqual(self.depot.resoudre("tardive"), self.sha("tardive"))
        self.assertEqual(self.depot.avis, [])

    def test_le_distant_passe_avant_les_references_locales(self):
        self.git("branch", "--quiet", "vehicules", "origin/vehicules", dans=self.clone)
        neuf = self.avancer("vehicules")
        self.assertNotEqual(self.sha("vehicules", self.clone), neuf)
        self.assertEqual(self.depot.resoudre("vehicules"), neuf)

    def test_pull_request_inexistante(self):
        for recuperer in (True, False):
            with self.assertRaisesRegex(RuntimeError, "pull request 99 introuvable"):
                self.depot.resoudre("99", recuperer)
        code, _, erreurs = self.lancer("99")
        self.assertEqual(code, 2)
        self.assertIn("Erreur : pull request 99 introuvable sur « origin »", erreurs)

    def test_un_nombre_n_est_jamais_un_debut_de_sha(self):
        arbre = self.sha("tronc^{tree}", self.clone)
        for i in range(2000):
            sha = self.git("commit-tree", "-m", f"essai {i}", arbre, dans=self.clone)
            if sha[:4].isdigit():
                break
        self.assertEqual(self.depot.locale(sha[:4]), sha)
        for recuperer in (True, False):
            with self.assertRaisesRegex(RuntimeError, "pull request"):
                self.depot.resoudre(sha[:4], recuperer)

    def test_pull_request_deja_recuperee_sans_fetch(self):
        self.git("fetch", "--quiet", "origin", "refs/pull/5/head:refs/remotes/origin/pr/5", dans=self.clone)
        self.assertEqual(self.depot.resoudre("5", recuperer=False), self.sha("vehicules"))

    def test_nom_complet_pris_tel_quel(self):
        self.assertEqual(self.depot.resoudre("7"), self.sha("quartier"))
        self.assertEqual(self.depot.resoudre("refs/heads/7"), self.sha("refs/heads/7"))
        self.assertEqual(self.depot.resoudre("refs/pull/6/head"), self.sha("pluie"))
        self.assertEqual(self.depot.resoudre("refs/remotes/origin/7", recuperer=False), self.sha("refs/heads/7"))

    def test_commit_et_branche_jamais_envoyee(self):
        sha = self.sha("pluie")
        self.assertEqual(self.depot.resoudre(sha), sha)
        self.git("branch", "--quiet", "brouillon", "origin/quartier", dans=self.clone)
        self.assertEqual(self.depot.resoudre("brouillon"), self.sha("quartier"))
        self.assertEqual(len(self.depot.avis), 2)
        self.assertIn("absent de « origin »", self.depot.avis[1])
        code, _, erreurs = self.lancer("brouillon")
        self.assertEqual(code, 0)
        self.assertIn("Attention : « brouillon » est absent de « origin »", erreurs)

    def test_branche_supprimee_du_distant(self):
        # La branche de suivi qui reste dans le clone est périmée : elle ne doit pas servir.
        self.git("push", "--quiet", str(self.nu), ":refs/heads/quartier")
        self.assertIsNotNone(self.depot.locale("origin/quartier"))
        with self.assertRaisesRegex(RuntimeError, "introuvable sur « origin »"):
            self.depot.resoudre("quartier")

    def test_nom_de_branche_de_suivi_lu_sur_le_distant(self):
        # origin/nom désigne la branche du distant : la branche de suivi du clone, périmée, ne sert pas.
        neuf = self.avancer("vehicules")
        self.assertNotEqual(self.sha("origin/vehicules", self.clone), neuf)
        for nom in ("origin/vehicules", "refs/remotes/origin/vehicules"):
            self.assertEqual(self.depot.resoudre(nom), neuf)
        self.assertEqual(self.depot.avis, [])
        code, sortie, erreurs = self.lancer("origin/vehicules")
        self.assertEqual((code, erreurs), (0, ""))
        self.assertIn(f"| 1 | origin/vehicules | `{neuf[:7]}` | sans conflit |", sortie)
        self.git("push", "--quiet", str(self.nu), ":refs/heads/quartier")
        for nom in ("origin/quartier", "refs/remotes/origin/quartier"):
            with self.assertRaisesRegex(RuntimeError, r"introuvable sur « origin » \(cherché : refs/heads/quartier\)"):
                self.depot.resoudre(nom)
        self.assertEqual(self.depot.avis, [])
        self.assertEqual(self.depot.resoudre("origin/quartier", recuperer=False), self.sha("quartier"))

    def test_branche_de_suivi_d_un_autre_distant_refusee(self):
        self.git("remote", "add", "miroir", str(self.nu), dans=self.clone)
        self.git("fetch", "--quiet", "miroir", dans=self.clone)
        for nom in ("miroir/pluie", "refs/remotes/miroir/pluie"):
            with self.assertRaisesRegex(RuntimeError, "branche de suivi"):
                self.depot.resoudre(nom)
            self.assertEqual(self.depot.resoudre(nom, recuperer=False), self.sha("pluie"))
        self.assertEqual(self.depot.avis, [])

    def test_distant_injoignable(self):
        self.git("branch", "--quiet", "vehicules", "origin/vehicules", dans=self.clone)
        self.couper()
        for nom in ("vehicules", "5", "tronc"):
            with self.assertRaisesRegex(RuntimeError, "n'a pas pu être lu"):
                self.depot.resoudre(nom)
        code, sortie, erreurs = self.lancer("vehicules")
        self.assertEqual((code, sortie), (2, ""))
        self.assertIn("--sans-fetch", erreurs)
        self.assertEqual(self.lancer("--paires", "vehicules", "tronc")[0], 2)

    def test_sans_fetch_branche_de_suivi_avant_branche_locale(self):
        self.git("branch", "--quiet", "vehicules", "origin/tronc", dans=self.clone)
        self.couper()
        self.assertEqual(self.depot.resoudre("vehicules", recuperer=False), self.sha("vehicules"))
        self.assertEqual(self.depot.resoudre("tronc", recuperer=False), self.sha("tronc"))
        with self.assertRaisesRegex(RuntimeError, "pull request 5 introuvable"):
            self.depot.resoudre("5", recuperer=False)
        code, sortie, _ = self.lancer("--sans-fetch", "vehicules", "quartier")
        self.assertEqual(code, 0)
        self.assertIn(f"| 1 | vehicules | `{self.sha('vehicules')[:7]}` | sans conflit |", sortie)

    def test_le_fetch_ne_deplace_aucune_branche_de_suivi(self):
        neufs = [self.avancer("vehicules"), self.avancer("tronc", "tronc.txt", "tronc\n")]
        self.git("symbolic-ref", "HEAD", "refs/heads/vehicules", dans=self.nu)
        avant = self.etat()
        self.assertEqual([self.depot.resoudre(n) for n in ("vehicules", "tronc")], neufs)
        self.depot.resoudre("5")
        self.assertEqual(self.lancer("vehicules", "7", "--suite", "--godot", str(self.faux["godot-ok"]))[0], 0)
        self.assertEqual(self.etat(), avant)
        self.assertNotEqual(self.sha("origin/vehicules", self.clone), neufs[0])

    def test_references_invalides_ne_modifient_pas_les_refs(self):
        avant = self.etat()
        invalides = ("refs/heads/vehicules:refs/heads/essai",
                     "refs/heads/*", "refs/heads/vehicules~1", "refs/heads/../essai")
        for nom in invalides:
            for recuperer in (True, False):
                with self.subTest(nom=nom, recuperer=recuperer):
                    with self.assertRaisesRegex(RuntimeError, "nom de référence invalide"):
                        self.depot.resoudre(nom, recuperer)
                    self.assertEqual(self.etat(), avant)
            code, sortie, erreurs = self.lancer(nom)
            self.assertEqual((code, sortie), (2, ""))
            self.assertIn("nom de référence invalide", erreurs)
            self.assertEqual(self.etat(), avant)

    def test_fichier_accentue_en_conflit(self):
        self.assertEqual(self.depot.fusionner(self.sha("moto"), self.sha("taxi"))[1], ["véhicule.txt"])
        code, sortie, _ = self.lancer("8", "9")
        self.assertEqual(code, 1)
        self.assertIn("| 2 | #9 | `%s` | **conflit** sur 1 fichier(s) : `véhicule.txt` |" % self.sha("taxi")[:7], sortie)
        code, sortie, _ = self.lancer("--paires", "8", "9", "7")
        self.assertEqual(code, 1)
        self.assertIn("| #8 et #9 | `véhicule.txt` |", sortie)

    def test_nom_de_fichier_non_utf8(self):
        # « véhicule.txt » en Latin-1 : é est l'octet 0xE9, illisible en UTF-8.
        latin = os.fsdecode(b"v\xe9hicule.txt")
        try:
            self.branche("la", "tronc", latin, "moto\n")
            self.branche("lb", "tronc", latin, "taxi\n")
        except OSError as e:
            self.skipTest(f"ce système de fichiers refuse le nom : {e}")
        self.git("push", "--quiet", str(self.nu), "refs/heads/la", "refs/heads/lb")
        self.assertEqual(self.depot.fusionner(self.depot.resoudre("la"), self.depot.resoudre("lb"))[1], ["v\ufffdhicule.txt"])
        code, sortie, erreurs = self.lancer("la", "lb")
        self.assertEqual((code, erreurs), (1, ""))
        self.assertIn("**conflit** sur 1 fichier(s) : `v\ufffdhicule.txt`", sortie)
        self.assertEqual(self.lancer("--paires", "la", "lb")[0], 1)

    def test_codes_de_sortie(self):
        code, sortie, erreurs = self.lancer("5", "#7")
        self.assertEqual((code, erreurs), (0, ""))
        self.assertIn(f"sur `tronc` (`{self.sha('tronc')[:7]}`), méthode `merge`", sortie)
        self.assertIn(f"| 2 | #7 | `{self.sha('quartier')[:7]}` | sans conflit |", sortie)
        self.assertEqual(self.lancer("5", "6", "7")[0], 1)
        self.assertEqual(self.lancer("--methode", "squash", "5", "7")[0], 0)
        self.assertEqual(self.lancer("branche-absente")[0], 2)
        self.assertEqual(self.lancer("--paires", "5", "7")[0], 0)
        self.assertEqual(self.lancer("--paires", "5", "6")[0], 1)

    def test_base_par_defaut(self):
        sortie, erreurs = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(sortie), contextlib.redirect_stderr(erreurs):
            code = main(["5"], Depot(self.clone))
        self.assertEqual(code, 2)
        self.assertIn("« developpement/regles-missions » introuvable", erreurs.getvalue())

    def test_paires_refuse_les_options_sans_effet(self):
        for options in (["--suite"], ["--methode", "squash"], ["--methode", "merge"], ["--base", "tronc"]):
            with self.assertRaises(SystemExit) as sortie, contextlib.redirect_stderr(io.StringIO()) as erreurs:
                main(["--paires", *options, "5", "7"], Depot(self.clone))
            self.assertEqual(sortie.exception.code, 2)
            self.assertIn("--paires", erreurs.getvalue())

    def test_suite_reussie_sans_trace(self):
        hook = self.clone / ".git" / "hooks" / "post-checkout"
        hook.write_text(f"#!/bin/sh\necho HOOK >> '{self.clone}/hook.log'\n", encoding="utf-8")
        hook.chmod(0o755)
        # Un dossier de travail de l'utilisateur, déplacé : son enregistrement doit rester.
        ailleurs = self.clone.with_name("ailleurs")
        self.git("-c", "core.hooksPath=/dev/null", "worktree", "add", "--quiet", "--detach", str(ailleurs), "HEAD",
                 dans=self.clone)
        ailleurs.rename(ailleurs.with_name("deplace"))
        avant = self.etat()
        self.assertIn("ailleurs", avant[1])
        code, sortie, _ = self.lancer("--suite", "--godot", str(self.faux["godot-ok"]), "5", "7")
        self.assertEqual(code, 0)
        self.assertIn("Suite complète sur le résultat : réussie.", sortie)
        self.assertEqual(self.etat(), avant)
        self.assertFalse((self.clone / "hook.log").exists())

    def test_suite_en_echec_code_3(self):
        avant = self.etat()
        code, sortie, _ = self.lancer("--suite", "--godot", str(self.faux["godot-ko"]), "5", "7")
        self.assertEqual(code, 3)
        self.assertIn("en échec (code 1)", sortie)
        self.assertEqual(self.etat(), avant)
        # Un conflit garde le code 1 et ne lance rien.
        self.assertEqual(self.lancer("--suite", "--godot", str(self.faux["godot-ko"]), "5", "6")[0], 1)

    def test_godot_relatif_rendu_absolu(self):
        relatif = os.path.relpath(self.faux["godot-ok"])
        self.assertEqual(trouver_godot(relatif), str(self.faux["godot-ok"]))
        self.assertEqual(self.lancer("--suite", "--godot", relatif, "5")[0], 0)
        self.assertEqual(trouver_godot("git"), os.path.abspath(shutil.which("git")))

    def test_godot_introuvable_avant_tout(self):
        self.couper()  # s'il interrogeait le distant d'abord, l'erreur parlerait du distant
        avant = self.etat()
        for godot in ("./godot-absent", "godot-absent-du-path", str(self.clone / "jeu.txt")):
            code, sortie, erreurs = self.lancer("--suite", "--godot", godot, "5")
            self.assertEqual((code, sortie), (2, ""))
            self.assertIn("Erreur : Godot introuvable ou non exécutable", erreurs)
        self.assertEqual(self.etat(), avant)

    def test_echec_du_dossier_temporaire_code_2(self):
        class SansDossier(Depot):
            def git(self, *args, verifier=True):
                if "worktree" in args:
                    raise RuntimeError("git worktree add : fatal: simulé")
                return super().git(*args, verifier=verifier)

        erreurs = io.StringIO()
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(erreurs):
            code = main(["--base", "tronc", "--suite", "--godot", str(self.faux["godot-ok"]), "5"],
                        SansDossier(self.clone))
        self.assertEqual(code, 2)
        self.assertIn("Erreur : git worktree add", erreurs.getvalue())


if __name__ == "__main__":
    unittest.main()
