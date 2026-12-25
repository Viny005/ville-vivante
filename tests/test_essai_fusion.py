import subprocess
import tempfile
import unittest
from pathlib import Path

from tools.essai_fusion import Depot, IDENTITE, paires, rapport_ordre, rapport_paires, rejouer


class EssaiFusionTests(unittest.TestCase):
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

    def git(self, *args):
        env = {**IDENTITE, "PATH": __import__("os").environ["PATH"], "HOME": self.tmp.name}
        return subprocess.run(["git", "-c", "commit.gpgsign=false", *args], cwd=self.chemin, env=env,
                              check=True, capture_output=True, text=True).stdout.strip()

    def ecrire(self, fichier, contenu, message):
        (self.chemin / fichier).write_text(contenu, encoding="utf-8")
        self.git("add", fichier)
        self.git("commit", "--quiet", "-m", message)

    def branche(self, nom, depuis, fichier, contenu):
        self.git("checkout", "--quiet", "-b", nom, depuis)
        self.ecrire(fichier, contenu, nom)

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


if __name__ == "__main__":
    unittest.main()
