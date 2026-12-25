import json
import os
import subprocess
import tempfile
import threading
import unittest
from unittest import mock
from datetime import datetime, timedelta, timezone
from pathlib import Path
from tools.studio import __main__ as outil
from tools.studio import regles as r
from tools.studio import trace
from tools.studio.stockage import Conflit, Fichier, Git, appliquer

T0 = datetime(2026, 12, 25, 20, 0, tzinfo=timezone.utc)
RACINE = Path(__file__).parents[1]


def agent(nom, **plus):
    return dict(nom=nom, connecte=True, relit=True, competences={"jeu": 2, "qa": 1}, **plus)


def etat():
    e = {"version": 1, "taches": {}, "agents": {"a": agent("A"), "b": agent("B"), "c": agent("C")}}
    for code, fichiers in (("T-1", ["jeu/world.gd"]), ("T-2", ["jeu/"]), ("T-3", ["docs/"])):
        r.proposer(e, T0, "a", code, "jeu", fichiers, "test", code=code)
    return e


class TraceTests(unittest.TestCase):
    def setUp(self):
        self.etat = etat()
        self.etat["agents"]["a"]["responsable"] = "Viny005"

    def test_signature_complete_ou_signalee(self):
        self.assertEqual(trace.manques("Titre\n\n" + trace.signature("Viny005", "a", "T-1"), self.etat), [])
        self.assertEqual(len(trace.manques("Titre", self.etat)), 3)
        for texte, motif in ((trace.signature("nfabrice2011", "a", None), "dépend de Viny005"),
                             (trace.signature("Viny005", "zz", None), "agent inconnu"),
                             (trace.signature("personne@exemple.org", "humain", None), "responsable inconnu"),
                             (trace.signature("Viny005, personne@exemple.org", "a", None), "responsable inconnu"),
                             (trace.signature("Viny005", "a", "T-999"), "tâche inconnue")):
            self.assertIn(motif, " ".join(trace.manques(texte, self.etat)))
        self.assertEqual(len(trace.manques("Responsable: \nAgent: \nTache: \n\n## Suite", self.etat)), 3)

    def test_journal_controle_et_fusion_sur_un_vrai_depot(self):
        with tempfile.TemporaryDirectory() as d:
            def git(*a, **env):
                f = subprocess.run(["git", "-C", d, *a], capture_output=True, text=True, encoding="utf-8", env={**os.environ, **env})
                if f.returncode:
                    raise RuntimeError(f.stderr)
                return f.stdout
            def commit(message, adresse="x@users.noreply.github.com", date="2026-12-26T10:00:00Z"):
                git("commit", "-q", "--allow-empty", "-m", message, GIT_AUTHOR_NAME="N", GIT_COMMITTER_NAME="N",
                    GIT_AUTHOR_EMAIL=adresse, GIT_COMMITTER_EMAIL=adresse, GIT_AUTHOR_DATE=date, GIT_COMMITTER_DATE=date)
                return git("rev-parse", "HEAD").strip()
            git("init", "-q")
            base = commit("Ancien", date="2026-12-25T10:00:00Z")
            commit("Coordination : reserver T-1 a")
            bon = commit("Bon | titre\n\n" + trace.signature("Viny005", "a", "T-1"))
            nu = commit("Sans signature", adresse="prive@exemple.org")
            git("update-ref", "refs/remotes/origin/a/x", nu)
            erreurs, avertissements = trace.controler(git, base, nu, trace.signature("Viny005", "a", "T-1"), self.etat)
            self.assertEqual((len(erreurs), len(avertissements)), (3, 1))
            self.assertNotIn("prive", " ".join(erreurs + avertissements))
            traces = {}
            envoi = [{"before": base, "after": nu, "ref": "refs/heads/a/x", "actor": {"login": "nfabrice2011"}}]
            constats = trace.relever(git, envoi, traces, self.etat)
            self.assertEqual(set(traces), {base, bon, nu})
            self.assertTrue(any("envoyé par nfabrice2011" in x[2] for x in constats))
            self.assertEqual(trace.relever(git, envoi, traces, self.etat), [])
            texte = trace.journal(traces, "o/d", self.etat)
            self.assertIn("nfabrice2011 ✓", texte)
            self.assertIn("Bon \\| titre", texte)
            self.assertNotIn("exemple.org", texte)
            self.assertEqual(trace.resume(git, base, nu), "Responsable: Viny005\nAgent: a\nTache: T-1")

            # GitHub absent au premier passage, puis de retour.
            traces = {}
            trace.relever(git, [], traces, self.etat)
            self.assertFalse(traces[bon]["verifie"])
            self.assertIn("envoyé par nfabrice2011", str(trace.relever(git, envoi, traces, self.etat)))
            self.assertTrue(traces[bon]["verifie"])

            # Le titre de l'ordonnanceur ne dispense pas un commit de jeu.
            corps = trace.signature("Viny005", "a", "T-1")
            Path(d, "jeu.gd").write_text("un\n")
            git("add", ".")
            faux = commit("Coordination : ajouter les oiseaux")
            self.assertEqual(len(trace.controler(git, nu, faux, corps, self.etat)[0]), 3)

            # Un commit suivant bien signé reprend les commits oubliés, un commit mal signé non.
            pour = f"\nSigne-Pour: {nu}\nSigne-Pour: {faux}"
            self.assertTrue(trace.controler(git, base, commit("Reprise" + pour), corps, self.etat)[0])
            reprise = commit("Reprise\n\n" + corps + pour)
            git("update-ref", "refs/remotes/origin/a/x", reprise)
            self.assertEqual(len(trace.controler(git, base, reprise, corps, self.etat)[0]), 3)   # reste la fausse reprise
            trace.relever(git, [], traces, self.etat)
            self.assertEqual(traces[nu]["agent"], "a")

            # Une fusion vide est ignorée, une résolution de conflit doit être signée.
            def fusionner(contenu):
                git("checkout", "-q", "-B", "cote", reprise)
                Path(d, "jeu.gd").write_text("deux\n")
                git("commit", "-q", "-am", "Côté\n\n" + corps, GIT_AUTHOR_NAME="N", GIT_COMMITTER_NAME="N", GIT_AUTHOR_EMAIL="x", GIT_COMMITTER_EMAIL="x")
                cote = git("rev-parse", "HEAD").strip()
                git("checkout", "-q", "-B", "tronc", reprise)
                Path(d, "jeu.gd" if contenu else "autre.gd").write_text("trois\n")
                git("add", ".")
                commit("Tronc\n\n" + corps)
                subprocess.run(["git", "-C", d, "merge", "-q", "--no-commit", "--no-ff", cote], capture_output=True,
                               env={**os.environ, "GIT_COMMITTER_NAME": "N", "GIT_COMMITTER_EMAIL": "x"})
                if contenu:
                    Path(d, "jeu.gd").write_text(contenu)
                git("add", ".")
                return trace.controler(git, reprise, commit("Merge branch 'cote'"), corps, self.etat)[0]
            self.assertEqual(fusionner(None), [])
            self.assertEqual(len(fusionner("quatre\n")), 3)


class Memoire:
    """Même contrat que GitHub ; `intrus` écrit entre la lecture et l'écriture."""
    def __init__(self, e, intrus=None):
        self.brut, self.n, self.intrus, self.verrou = json.dumps(e), 0, intrus, threading.Lock()

    def lire(self):
        with self.verrou:
            return json.loads(self.brut), self.n

    def ecrire(self, e, repere, message):
        if self.intrus:
            intrus, self.intrus = self.intrus, None
            appliquer(self, intrus, "intrus")
        with self.verrou:
            if repere != self.n:
                raise Conflit
            self.brut, self.n = json.dumps(e), self.n + 1


class ReservationTests(unittest.TestCase):
    def test_deux_demandes_simultanees_un_seul_porteur(self):
        m, gagnants = Memoire(etat()), []
        def tenter(nom):
            try:
                appliquer(m, lambda e: r.reserver(e, T0, nom, "T-1", "x/" + nom), "", essais=20)
                gagnants.append(nom)
            except r.Refus:
                pass
        fils = [threading.Thread(target=tenter, args=(n,)) for n in "abc"]
        [f.start() for f in fils]
        [f.join() for f in fils]
        self.assertEqual(len(gagnants), 1)
        self.assertEqual(m.lire()[0]["taches"]["T-1"]["porteur"], gagnants[0])

    def test_ecriture_perimee_revalidee(self):
        m = Memoire(etat(), intrus=lambda e: r.reserver(e, T0, "b", "T-1", "b/x"))
        with self.assertRaises(r.Refus):
            appliquer(m, lambda e: r.reserver(e, T0, "a", "T-1", "a/x"), "")
        self.assertEqual(m.lire()[0]["taches"]["T-1"]["porteur"], "b")

    def test_perimetres(self):
        e = etat()
        r.reserver(e, T0, "a", "T-1", "a/x")
        with self.assertRaisesRegex(r.Refus, "fichiers"):
            r.reserver(e, T0, "b", "T-2", "b/x")
        r.reserver(e, T0, "b", "T-3", "b/x")
        for x, y, attendu in (("a/b", "a/bc", False), ("a/b", "a/b/c", True), ("a/tr*", "a/traffic.gd", True),
                              ("a/tr*", "a/world.gd", False), ("a", "a/tr*", True), ("./a/", "a", True), (".", "jeu/world.gd", True),
                              ("./", "a/tr*", True), (".github/", "github/", False), (".github/x", ".github/", True)):
            self.assertEqual(r.chevauchent(x, y), attendu, (x, y))
            self.assertEqual(r.chevauchent(y, x), attendu, (y, x))

    def test_branche_dediee_et_charge(self):
        e = etat()
        with self.assertRaises(r.Refus):
            r.reserver(e, T0, "a", "T-1", "main")
        r.reserver(e, T0, "a", "T-1", "a/x")
        with self.assertRaisesRegex(r.Refus, "nombre"):
            r.reserver(e, T0, "a", "T-3", "a/y")

    def test_fichiers_interdits_a_un_agent(self):
        e = etat()
        r.proposer(e, T0, "a", "ci", "jeu", [".github/workflows/"], "test", code="T-4", priorite=0)
        e["agents"]["a"]["interdits"] = [".github/"]
        self.assertNotIn("T-4", r.candidates(e, "a", T0))
        with self.assertRaisesRegex(r.Refus, "ne peut pas modifier"):
            r.reserver(e, T0, "a", "T-4", "a/x")
        self.assertEqual(r.candidates(e, "b", T0)[0], "T-4")

    def test_ancien_porteur_ne_peut_plus_ecrire(self):
        e = etat()
        r.reserver(e, T0, "a", "T-1", "a/x")
        ancienne = e["taches"]["T-1"]["generation"]
        r.liberer(e, T0, "a", "T-1", 1, reprise="commit abc")
        r.reserver(e, T0, "a", "T-1", "a/x")
        with self.assertRaisesRegex(r.Refus, "dépassée"):
            r.terminer(e, T0, "a", "T-1", "abc", "lien", generation=ancienne)
        self.assertEqual(e["taches"]["T-1"]["reprise"], "commit abc")


class ChoixTests(unittest.TestCase):
    def test_bloquantes_dabord_et_dependances(self):
        e = etat()
        r.proposer(e, T0, "a", "suite", "jeu", ["x"], "test", code="T-4", priorite=0, dependances=["T-3"])
        self.assertEqual(r.candidates(e, "a", T0)[0], "T-3")
        self.assertNotIn("T-4", r.candidates(e, "a", T0))

    def test_proposer_pour_un_autre_agent(self):
        e = etat()
        code = r.proposer(e, T0, "a", "Aide", "jeu", ["aide/"], "test", pour="b")
        self.assertEqual(code, "T-100")
        self.assertEqual(r.candidates(e, "b", T0)[0], code)
        self.assertEqual(r.candidates(e, "c", T0)[-1], code)
        for champs, motif in ((dict(titre=" aide "), "déjà proposée"), (dict(domaine="inconnu"), "domaine inconnu"), (dict(pour="z"), "agent inconnu")):
            with self.assertRaisesRegex(r.Refus, motif):
                r.proposer(e, T0, "a", **{**dict(titre="Autre", domaine="jeu", fichiers=["y"], criteres="test"), **champs})

    def test_importer_deux_fois_ne_double_pas(self):
        e = etat()
        lot = [dict(titre="Neuve", domaine="jeu", fichiers=["n/"], criteres="test", priorite=0), {"titre": "vide"}, 3]
        ajoutees, refusees = r.importer(e, T0, "b", lot)
        self.assertEqual((len(ajoutees), len(refusees)), (1, 2))
        self.assertEqual(e["taches"][ajoutees[0]]["priorite"], 1)
        self.assertEqual(r.importer(e, T0, "b", lot[:1]), ([], []))

    def test_transmettre_ne_tourne_pas_en_rond(self):
        e = etat()
        r.transmettre(e, T0, "a", "T-3", "je ne lance pas Godot", vers="b")
        self.assertEqual(r.candidates(e, "b", T0)[0], "T-3")
        self.assertNotIn("T-3", r.candidates(e, "a", T0))
        with self.assertRaisesRegex(r.Refus, "ne peut pas la recevoir"):
            r.transmettre(e, T0, "b", "T-3", "trop long", vers="a")
        r.reserver(e, T0, "b", "T-3", "b/x")
        with self.assertRaisesRegex(r.Refus, "réservation dépassée"):
            r.transmettre(e, T0, "b", "T-3", "trop long")
        r.transmettre(e, T0, "b", "T-3", "trop long", generation=1, reprise="commit abc")
        self.assertEqual((e["taches"]["T-3"]["pour"], e["taches"]["T-3"]["reprise"]), ("c", "commit abc"))
        r.transmettre(e, T0, "c", "T-3", "hors de mon domaine")
        t = e["taches"]["T-3"]
        self.assertEqual((t["etat"], [x["de"] for x in t["transferts"]]), ("PROPOSEE", ["a", "b", "c"]))
        self.assertIn("sans preneur", [x[0] for x in r.surveiller(e, T0)])
        self.assertFalse(any("T-3" in r.candidates(e, n, T0) for n in "abc"))

    def test_reformuler_rouvre_puis_laisse_decider(self):
        e = etat()
        for tour in range(r.REPRISES_MAX + 1):
            for n in "abc":
                r.transmettre(e, T0, n, "T-3", "non")
            if tour < r.REPRISES_MAX:
                with self.assertRaisesRegex(r.Refus, "rien n'a changé"):
                    r.reformuler(e, T0, "a", "T-3")
                r.reformuler(e, T0, "a", "T-3", criteres=f"plus petit {tour}")
        with self.assertRaisesRegex(r.Refus, "Merveil décide"):
            r.reformuler(e, T0, "a", "T-3", criteres="encore")

    def test_pull_request_confiee_au_plus_apte_puis_transmise(self):
        e = etat()
        e["agents"]["c"]["competences"]["jeu"] = 3
        r.reserver(e, T0, "a", "T-1", "a/x")
        r.terminer(e, T0, "a", "T-1", "s" * 40, "lien", 1)
        vue = dict(numero=7, titre="PR", branche="a/x", sha="s" * 40, auteur=None)
        r.suivre_prs(e, T0, [vue])
        pr = e["prs"]["7"]
        self.assertEqual((pr["auteur"], pr["gerant"], e["taches"]["T-1"]["relecteur"], pr["suite"]), ("a", "c", "c", "relire le dernier commit"))
        with self.assertRaisesRegex(r.Refus, "ne peut pas suivre"):
            r.transmettre_pr(e, T0, "c", 7, "hors sujet", vers="a")
        r.transmettre_pr(e, T0, "c", 7, "hors sujet")
        self.assertEqual((pr["gerant"], e["taches"]["T-1"]["relecteur"]), ("b", "b"))
        self.assertEqual(r.suivre_prs(e, T0, [vue]), [])
        r.relire(e, T0, "b", "T-1", "s" * 40, True, "lien")
        r.suivre_prs(e, T0, [vue])
        self.assertEqual(pr["suite"], "fusionner selon FUSIONS.md")
        ouverte, vert = {"state": "open", "mergeable": True, "base": {"ref": "developpement/x"}}, [("Suite complète", "success"), ("Scorecard", "skipped")]
        juste = lambda sha: sha == "s" * 40
        self.assertEqual(r.empechements(e, 7, "b", ouverte, vert, juste), [])
        for agent_, detail, controles, meme, motif in (
                ("a", ouverte, vert, juste, "son propre travail"), ("b", {**ouverte, "mergeable": None}, vert, juste, "conflit"),
                ("b", ouverte, [("CodeQL", "success")], juste, "Godot"),
                ("b", {**ouverte, "base": {"ref": "main"}}, vert, juste, "version commune"),
                ("b", ouverte, [("controler (20, abc) / Suite complète", "success")], juste, "Godot"), ("b", ouverte, vert + [("CodeQL", None)], juste, "en cours"),
                ("b", ouverte, vert, lambda sha: False, "dernier code")):
            self.assertIn(motif, " ".join(r.empechements(e, 7, agent_, detail, controles, meme)))
        r.suivre_prs(e, T0, [{**vue, "sha": "z" * 40, "conflit": True}])
        self.assertEqual(pr["suite"], "résoudre le conflit")
        r.suivre_prs(e, T0, [])
        self.assertEqual(e["prs"], {})

    def test_sans_acces_a_github_un_agent_relit_mais_ne_suit_pas(self):
        e = etat()
        e["agents"]["c"].update(fusionne=False, competences={"jeu": 3})
        r.reserver(e, T0, "a", "T-1", "a/x")
        r.terminer(e, T0, "a", "T-1", "s" * 40, "lien", 1)
        e["prs"] = {"7": {"ecartes": [], "transferts": [], "gerant": "c"}}
        r.suivre_prs(e, T0, [dict(numero=7, titre="PR", branche="a/x", sha="s" * 40, auteur="a")])
        self.assertEqual((e["prs"]["7"]["gerant"], e["taches"]["T-1"]["relecteur"]), ("b", "c"))
        with self.assertRaisesRegex(r.Refus, "ne peut pas suivre"):
            r.transmettre_pr(e, T0, "b", 7, "occupé", vers="c")

    def test_reserve_basse_demande_des_propositions(self):
        e = etat()
        manque = lambda: [x for x in r.surveiller(e, T0) if x[0] == "réserve"]
        self.assertEqual(manque(), [])
        r.reserver(e, T0, "a", "T-2", "a/x")
        self.assertEqual(len(manque()), 1)

    def test_resultats_departagent(self):
        e = etat()
        e["taches"] = {"T-3": e["taches"]["T-3"]}
        e["agents"]["c"]["resultats"] = {"jeu": {"valides": 4, "refuses": 0}}
        self.assertEqual(r.repartir(e, T0), {"c": "T-3"})

    def test_repartition_sans_conflit(self):
        e = etat()
        choix = r.repartir(e, T0)
        self.assertEqual(len(choix), 2)
        self.assertNotEqual({"T-1", "T-2"}, set(choix.values()))
        self.assertTrue(all(t["etat"] == "PRETE" for t in e["taches"].values()))

    def test_blocage_transmis_a_un_autre(self):
        e = etat()
        r.reserver(e, T0, "a", "T-1", "a/x")
        r.liberer(e, T0, "a", "T-1", 1, bloque="outil absent")
        with self.assertRaisesRegex(r.Refus, "blocage"):
            r.reserver(e, T0, "a", "T-1", "a/x")
        self.assertNotIn("T-1", r.candidates(e, "a", T0))
        self.assertIn("T-1", r.candidates(e, "b", T0))

    def test_quota_et_pause(self):
        e = etat()
        r.reserver(e, T0, "a", "T-1", "a/x")
        r.quota(e, T0, "a", "2026-12-25T22:00:00Z")
        self.assertEqual(e["taches"]["T-1"]["etat"], "PRETE")
        self.assertEqual(r.candidates(e, "a", T0), [])
        r.surveiller(e, T0 + timedelta(hours=3))
        self.assertTrue(r.candidates(e, "a", T0 + timedelta(hours=3)))
        e["agents"]["a"]["pause"] = True
        self.assertEqual(r.candidates(e, "a", T0 + timedelta(hours=3)), [])


class RelectureTests(unittest.TestCase):
    def setUp(self):
        self.e = etat()
        r.reserver(self.e, T0, "a", "T-1", "a/x")
        r.terminer(self.e, T0, "a", "T-1", "abc1234", "lien", 1)

    def test_jamais_par_soi_meme_ni_sur_un_autre_commit(self):
        self.assertIn(self.e["taches"]["T-1"]["relecteur"], ("b", "c"))
        with self.assertRaises(r.Refus):
            r.relire(self.e, T0, "a", "T-1", "abc1234", True, "lien")
        with self.assertRaisesRegex(r.Refus, "commit"):
            r.relire(self.e, T0, "b", "T-1", "autre", True, "lien")

    def test_un_ancien_porteur_ne_relit_pas_son_travail_transmis(self):
        e = etat()
        r.reserver(e, T0, "a", "T-1", "a/x")
        r.transmettre(e, T0, "a", "T-1", "bloqué", vers="b", generation=1, reprise="abc1234")
        r.reserver(e, T0, "b", "T-1", "b/x")
        t = e["taches"]["T-1"]
        r.terminer(e, T0, "b", "T-1", "abc1234", "lien", t["generation"])
        self.assertEqual(t["relecteur"], "c")
        r.suivre_prs(e, T0, [dict(numero=7, titre="PR", branche="b/x", sha="abc1234", auteur="a")])
        self.assertEqual((e["prs"]["7"]["auteur"], e["prs"]["7"]["gerant"]), ("a", "c"))
        for ancien in "ab":
            with self.assertRaisesRegex(r.Refus, "propre travail"):
                r.relire(e, T0, ancien, "T-1", "abc1234", True, "lien")
            with self.assertRaisesRegex(r.Refus, "ne peut pas suivre"):
                r.transmettre_pr(e, T0, "c", 7, "autre", vers=ancien)
        r.relire(e, T0, "c", "T-1", "abc1234", True, "lien")
        self.assertEqual(t["etat"], "VALIDEE")

    def test_fusion_annulee_rouvre_et_bloque_les_dependantes(self):
        r.proposer(self.e, T0, "a", "suite", "jeu", ["x"], "test", code="T-4", dependances=["T-1"])
        r.relire(self.e, T0, "b", "T-1", "abc1234", True, "lien")
        r.integrer(self.e, T0, "T-1", "f" * 40)
        self.assertEqual(r.attente(self.e, "T-4"), [])
        with self.assertRaisesRegex(r.Refus, "commit d'annulation"):
            r.annuler(self.e, T0, "T-1", "f" * 40)
        r.annuler(self.e, T0, "T-1", "e" * 40)
        self.assertEqual((r.attente(self.e, "T-4"), self.e["taches"]["T-1"]["etat"]), (["T-1"], "PRETE"))
        self.assertNotIn("revue", self.e["taches"]["T-1"])

    def test_accord_et_refus(self):
        r.relire(self.e, T0, "b", "T-1", "abc1234", False, "lien")
        self.assertEqual(self.e["taches"]["T-1"]["etat"], "RESERVEE")
        r.terminer(self.e, T0, "a", "T-1", "def5678", "lien", 1)
        r.relire(self.e, T0, "b", "T-1", "def5678", True, "lien")
        self.assertEqual(self.e["taches"]["T-1"]["etat"], "VALIDEE")
        self.assertEqual(self.e["agents"]["a"]["resultats"]["jeu"], {"valides": 1, "refuses": 1})

    def test_autre_famille_preferee_sans_exclure(self):
        self.e["agents"]["a"]["famille"] = self.e["agents"]["b"]["famille"] = "f"
        self.assertEqual(r.choisir_relecteur(self.e, "T-1", T0), "c")
        self.e["agents"]["c"]["pause"] = True
        self.assertEqual(r.choisir_relecteur(self.e, "T-1", T0), "b")


class LectureDesControlesTests(unittest.TestCase):
    def lire(self, code=0, **corps):
        rep = subprocess.CompletedProcess([], code, json.dumps(corps), "")
        with mock.patch.object(outil, "api", return_value=rep):
            return outil.lire_controles("o/d", "a" * 40)

    def test_une_lecture_en_echec_refuse(self):
        essai = lambda nom, app: dict(name=nom, conclusion="success", id=1, app={"slug": app})
        for echec in (dict(code=1), dict(message="indisponible"), dict(total_count=2, check_runs=[essai("x", "github-actions")])):
            with self.assertRaisesRegex(r.Refus, "illisibles"):
                self.lire(**echec)
        lus = self.lire(total_count=3, check_runs=[essai("Suite complète", "github-actions"), essai("Suite complète", "intrus"),
                                                    essai("controler (20, abc) / Suite complète", "github-actions")])
        self.assertEqual([(c["nom"], c["app"]) for c in lus], [("Suite complète", "github-actions")])


    def test_declaration_de_la_personne(self):
        accord = "J'accepte l'accord de contribution de Ville Vivante pour le contenu de cette pull request."
        def manque(auteur, commentaires, code=0):
            corps = [dict(user={"login": n}, body=t) for n, t in commentaires]
            with mock.patch.object(outil, "api", return_value=subprocess.CompletedProcess([], code, json.dumps(corps), "")):
                return bool(outil.declaration("Viny005/v", dict(user={"login": auteur}, number=1, body=None)))
        self.assertFalse(manque("Viny005", []))
        self.assertFalse(manque("nfabrice2011", [("nfabrice2011", accord)]))
        for autres in ([], [("Viny005", accord)], [("nfabrice2011", accord + "\n_Generated by [Claude Code](x)_")]):
            self.assertTrue(manque("nfabrice2011", autres))
        with self.assertRaisesRegex(r.Refus, "illisibles"):
            manque("nfabrice2011", [], code=1)


class SurveillanceTests(unittest.TestCase):
    def setUp(self):
        self.e = etat()
        r.reserver(self.e, T0, "a", "T-1", "a/x")

    def genres(self, minutes, activite=None):
        return [g for g, q, _ in r.surveiller(self.e, T0 + timedelta(minutes=minutes), activite) if q == "T-1"]

    def test_silence_puis_confirmation_puis_reattribution(self):
        self.assertEqual(self.genres(80), [])
        self.assertEqual(self.genres(95), ["confirmer"])
        self.assertEqual(self.genres(300), ["confirmer"])   # demande jamais publiée : le délai ne court pas
        r.demandes_publiees(self.e, T0 + timedelta(minutes=300))
        self.assertEqual(self.genres(330), ["confirmer"])
        self.assertEqual(self.genres(365, {"a/x": None}), ["lecture"])   # GitHub ne répond pas
        self.assertEqual(self.e["taches"]["T-1"]["porteur"], "a")
        self.assertEqual(self.genres(365), ["reattribuer"])
        self.assertEqual(self.e["taches"]["T-1"]["etat"], "PRETE")
        self.assertEqual(self.genres(366), [])

    def test_un_commit_ou_un_message_prolonge(self):
        self.assertEqual(self.genres(95, {"a/x": "2026-12-25T21:20:00Z"}), [])
        self.assertEqual(self.genres(175), ["confirmer"])
        r.renouveler(self.e, T0 + timedelta(minutes=180), "a", "T-1", 1, reprise="étape 2")
        self.assertEqual(self.genres(200), [])

    def test_automatisation_muette(self):
        self.e["agents"]["a"]["cadence_min"] = 60
        genre = lambda m: [g for g, q, _ in r.surveiller(self.e, T0 + timedelta(minutes=m)) if q == "a"]
        self.assertEqual(genre(0), ["automatisation"])
        r.battement(self.e, T0, "a", "lien", automatique=True)
        self.assertEqual(genre(120), [])
        self.assertEqual(genre(140), ["automatisation"])

    def test_relecteur_indisponible_remplace(self):
        r.terminer(self.e, T0, "a", "T-1", "abc", "lien", 1)
        premier = self.e["taches"]["T-1"]["relecteur"]
        self.e["agents"][premier]["pause"] = True
        r.surveiller(self.e, T0)
        self.assertNotIn(self.e["taches"]["T-1"]["relecteur"], (premier, "a"))


class StockageTests(unittest.TestCase):
    def test_quota_de_relecture_seul(self):
        e = etat()
        r.reserver(e, T0, "a", "T-1", "a/x")
        r.terminer(e, T0, "a", "T-1", "abc", "lien", 1)
        premier = e["taches"]["T-1"]["relecteur"]
        r.quota(e, T0, premier, "2026-12-25T22:00:00Z", relecture=True)
        r.surveiller(e, T0)
        self.assertNotIn(e["taches"]["T-1"]["relecteur"], (premier, "a"))
        self.assertTrue(r.disponible(e["agents"][premier], T0))
        r.terminer(e, T0, "a", "T-1", "def", "lien", 1)
        self.assertEqual((e["taches"]["T-1"]["sha"], e["taches"]["T-1"]["etat"]), ("def", "EN_REVUE"))

    def test_reprise_depuis_le_fichier(self):
        with tempfile.TemporaryDirectory() as d:
            f = Fichier(Path(d) / "etat.json")
            f.chemin.write_text(json.dumps(etat()), encoding="utf-8")
            appliquer(f, lambda e: r.reserver(e, T0, "a", "T-1", "a/x"), "")
            relu, version = Fichier(f.chemin).lire()
            self.assertEqual((relu["taches"]["T-1"]["porteur"], version), ("a", 2))
            appliquer(f, lambda e: None, "")
            self.assertEqual(f.lire()[1], 2)

    def test_fichier_ecritures_simultanees(self):
        with tempfile.TemporaryDirectory() as d:
            chemin, gagnants = Path(d) / "etat.json", []
            chemin.write_text(json.dumps(etat()), encoding="utf-8")
            def tenter(nom):
                try:
                    appliquer(Fichier(chemin), lambda e: r.reserver(e, T0, nom, "T-1", nom + "/x"), "", essais=50)
                    gagnants.append(nom)
                except r.Refus:
                    pass
            fils = [threading.Thread(target=tenter, args=(n,)) for n in "abc"]
            [f.start() for f in fils]
            [f.join() for f in fils]
            self.assertEqual(len(gagnants), 1)
            self.assertEqual([x.name for x in Path(d).iterdir()], ["etat.json"])

    def test_deux_clones_git(self):
        env = {**os.environ, "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_NOSYSTEM": "1"}
        with tempfile.TemporaryDirectory() as d:
            def git(*a, dossier=d):
                subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@example.invalid", *a],
                               cwd=dossier, check=True, capture_output=True, env=env)
            git("init", "--bare", "-b", "main", "serveur")
            git("clone", "serveur", "un")
            un = Path(d) / "un"
            (un / "etat.json").write_text(json.dumps(etat()), encoding="utf-8")
            (un / "autre.txt").write_text("intact", encoding="utf-8")
            git("add", ".", dossier=un)
            git("commit", "-m", "x", dossier=un)
            git("push", "origin", "HEAD:refs/heads/suivi", dossier=un)
            git("clone", "serveur", "deux")
            a, b = Git("suivi", "etat.json", un), Git("suivi", "etat.json", Path(d) / "deux")
            lu, repere = b.lire()
            appliquer(a, lambda e: r.reserver(e, T0, "a", "T-1", "a/x"), "a")
            with self.assertRaises(Conflit):
                b.ecrire(lu, repere, "périmé")
            with self.assertRaises(r.Refus):
                appliquer(b, lambda e: r.reserver(e, T0, "b", "T-1", "b/x"), "b")
            appliquer(b, lambda e: r.reserver(e, T0, "b", "T-3", "b/x"), "b")
            self.assertEqual(a.lire()[0]["taches"]["T-3"]["porteur"], "b")
            self.assertEqual(a.sur("show", "FETCH_HEAD:autre.txt"), "intact")
            self.assertEqual(a.sur("status", "--porcelain"), "")

    def test_etat_du_depot_coherent(self):
        e = json.loads((RACINE / "coordination/etat.json").read_text(encoding="utf-8"))
        for code, t in e["taches"].items():
            self.assertIn(t["etat"], r.ETATS, code)
            self.assertTrue(t["fichiers"] and t["criteres"], code)
            self.assertTrue(set(t.get("dependances", [])) <= set(e["taches"]), code)
            for role in ("porteur", "relecteur"):
                self.assertIn(t.get(role), [None, *e["agents"]], code)


if __name__ == "__main__":
    unittest.main()
