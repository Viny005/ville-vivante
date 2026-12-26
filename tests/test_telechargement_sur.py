"""Constats 14 et 15 de la revue de sécurité, sans accès au réseau."""
import contextlib
import hashlib
import io
import json
import os
import sys
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from unittest import mock

from tools import telecharger_ressources as t


def description(nom, contenu):
    return {"url": f"https://dl.polyhaven.org/{nom}", "size": len(contenu),
            "md5": hashlib.md5(contenu).hexdigest()}


class TestEmpreinteDuRegistre(unittest.TestCase):
    """Le site fournit le fichier et son MD5 : seul le registre permet de voir un remplacement."""

    def setUp(self):
        self._dossier = tempfile.TemporaryDirectory()
        self.addCleanup(self._dossier.cleanup)
        self.sortie = Path(self._dossier.name).resolve() / "tiers"
        self.registre = Path(self._dossier.name) / "registre.json"
        self.registre.write_text(json.dumps({"ressources": []}), encoding="utf-8")
        self.liste = Path(self._dossier.name) / "liste.json"
        self.liste.write_text(json.dumps([{"id": "a", "genre": "hdri"}]), encoding="utf-8")
        self.contenu = b"ciel d'origine"
        self.nom = "a_2k.hdr"
        self.chemin = "hdri/a/a_2k.hdr"

    def lire(self, url, limite=None):
        if "/files/" in url:
            return json.dumps({"hdri": {"2k": {"hdr": description(self.nom, self.contenu)}}}).encode()
        return self.contenu

    def lancer(self, *options):
        """Lance main() sur un registre et un dossier temporaires, avec un site simulé."""
        arguments = ["telecharger", "--liste", str(self.liste), "--sortie", str(self.sortie), *options]
        erreurs = io.StringIO()
        with mock.patch.object(t, "REGISTRE", self.registre), mock.patch.object(t, "ouvrir", self.lire), \
                mock.patch.object(sys, "argv", arguments), \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(erreurs):
            return t.main(), erreurs.getvalue()

    def inscrit(self):
        registre = json.loads(self.registre.read_text(encoding="utf-8"))
        return t.empreintes_inscrites(registre, "a")

    def test_fichier_remplace_sur_le_site_refuse(self):
        origine = hashlib.sha256(self.contenu).hexdigest()
        self.assertEqual(self.lancer()[0], 0)
        self.assertEqual(self.inscrit(), {self.chemin: origine})
        # Le site sert maintenant un autre fichier, avec une taille et un MD5 cohérents.
        self.contenu = b"ciel remplace"
        code, erreurs = self.lancer()
        self.assertEqual(code, 1)
        self.assertIn("empreinte différente du registre", erreurs)
        self.assertEqual(self.inscrit(), {self.chemin: origine})
        self.assertEqual((self.sortie / self.chemin).read_bytes(), b"ciel d'origine")

    def test_remplacement_seulement_avec_option_explicite(self):
        self.lancer()
        self.contenu = b"ciel remplace"
        code, erreurs = self.lancer("--remplacer-empreinte")
        self.assertEqual(code, 0)
        self.assertIn("ALERTE", erreurs)
        self.assertEqual(self.inscrit(), {self.chemin: hashlib.sha256(b"ciel remplace").hexdigest()})
        self.assertEqual((self.sortie / self.chemin).read_bytes(), b"ciel remplace")

    def test_fichier_local_different_du_registre_refuse(self):
        (self.sortie / "hdri/a").mkdir(parents=True)
        (self.sortie / self.chemin).write_bytes(self.contenu)
        with self.assertRaisesRegex(ValueError, "registre"):
            t.telecharger({"id": "a", "genre": "hdri"}, self.sortie, self.lire, {self.chemin: "0" * 64})

    def test_meme_empreinte_acceptee_sans_option(self):
        self.lancer()
        self.assertEqual(self.lancer(), (0, ""))

    def test_contournement_en_deux_passes_refuse(self):
        origine = hashlib.sha256(self.contenu).hexdigest()
        self.assertEqual(self.lancer()[0], 0)
        avant = self.registre.read_bytes()
        # Passe 1 : le site sert le même fichier sous un autre nom, pour faire oublier l'empreinte.
        self.nom = "b_2k.hdr"
        code, erreurs = self.lancer()
        self.assertEqual(code, 1)
        self.assertIn("absent du site : " + self.chemin, erreurs)
        self.assertEqual(self.registre.read_bytes(), avant)
        self.assertFalse((self.sortie / "hdri/a/b_2k.hdr").exists())
        # Passe 2 : le nom d'origine revient, avec un contenu remplacé.
        self.nom, self.contenu = "a_2k.hdr", b"ciel remplace"
        code, erreurs = self.lancer()
        self.assertEqual(code, 1)
        self.assertIn("empreinte différente du registre", erreurs)
        self.assertEqual(self.registre.read_bytes(), avant)
        self.assertEqual(self.inscrit(), {self.chemin: origine})
        self.assertEqual((self.sortie / self.chemin).read_bytes(), b"ciel d'origine")

    def test_chemin_inscrit_retire_seulement_avec_option_explicite(self):
        self.lancer()
        self.nom = "b_2k.hdr"
        code, erreurs = self.lancer("--remplacer-empreinte")
        self.assertEqual(code, 0)
        self.assertIn("ALERTE empreinte retirée du registre : " + self.chemin, erreurs)
        self.assertEqual(self.inscrit(), {"hdri/a/b_2k.hdr": hashlib.sha256(self.contenu).hexdigest()})

    def test_carte_inscrite_omise_par_le_site_refusee(self):
        cartes = {"Diffuse": b"couleur", "nor_gl": b"normales"}

        def lire(url, limite=None):
            if "/files/" in url:
                return json.dumps({carte: {"2k": {"jpg": description(f"a_{carte}_2k.jpg", contenu)}}
                                   for carte, contenu in cartes.items()}).encode()
            return next(c for carte, c in cartes.items() if f"a_{carte}_" in url)

        fiche = t.telecharger({"id": "a", "genre": "texture"}, self.sortie, lire)
        inscrites = {f["chemin"]: f["sha256"] for f in fiche["fichiers"]}
        self.assertEqual(len(inscrites), 2)
        del cartes["nor_gl"]
        with self.assertRaisesRegex(ValueError, "absent du site : texture/a/a_nor_gl_2k.jpg"):
            t.telecharger({"id": "a", "genre": "texture"}, self.sortie, lire, inscrites)


ENORME = 64 * 1024 * 1024


class Site(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/ok/redirige-dehors":
            self.send_response(302)
            self.send_header("Location", f"http://127.0.0.1:{self.server.server_port}/ailleurs/fichier")
            self.end_headers()
            return
        if self.path == "/ok/redirige-dedans":
            self.send_response(302)
            self.send_header("Location", "/ok/fichier")
            self.end_headers()
            return
        if self.path == "/ok/enorme":
            # Annonce et envoie ENORME octets ; note combien sont partis avant que le lecteur raccroche.
            self.send_response(200)
            self.send_header("Content-Length", str(ENORME))
            self.end_headers()
            self.server.envoyes = 0
            try:
                while self.server.envoyes < ENORME:
                    self.wfile.write(b"x" * 65536)
                    self.server.envoyes += 65536
            except OSError:
                pass
            finally:
                self.server.fini.set()
            return
        corps = b"x" * 100
        self.send_response(200)
        self.send_header("Content-Length", str(len(corps)))
        self.end_headers()
        self.wfile.write(corps)

    def log_message(self, *arguments):
        pass


class TestLecture(unittest.TestCase):
    """Serveur local : seul le préfixe /ok/ est autorisé le temps du test."""

    def setUp(self):
        self.serveur = HTTPServer(("127.0.0.1", 0), Site)
        fil = threading.Thread(target=self.serveur.serve_forever, args=(0.01,), daemon=True)
        fil.start()
        self.addCleanup(fil.join)
        self.addCleanup(self.serveur.server_close)
        self.addCleanup(self.serveur.shutdown)
        self.base = f"http://127.0.0.1:{self.serveur.server_port}"
        for correctif in (mock.patch.object(t, "AUTORISEES", (self.base + "/ok/",)),
                          mock.patch.dict(os.environ, {"no_proxy": "*", "NO_PROXY": "*"})):
            correctif.start()
            self.addCleanup(correctif.stop)

    def test_lecture_autorisee(self):
        self.assertEqual(t.ouvrir(self.base + "/ok/fichier"), b"x" * 100)
        self.assertEqual(t.ouvrir(self.base + "/ok/fichier", 100), b"x" * 100)

    def test_redirection_vers_adresse_autorisee_suivie(self):
        self.assertEqual(t.ouvrir(self.base + "/ok/redirige-dedans"), b"x" * 100)

    def test_redirection_hors_des_adresses_autorisees_refusee(self):
        with self.assertRaisesRegex(ValueError, "hôte inattendu.*ailleurs"):
            t.ouvrir(self.base + "/ok/redirige-dehors")

    def test_adresse_de_depart_non_autorisee_refusee(self):
        with self.assertRaisesRegex(ValueError, "hôte inattendu"):
            t.ouvrir(self.base + "/ailleurs/fichier")

    def test_lecture_bornee(self):
        with self.assertRaisesRegex(ValueError, "trop volumineuse"):
            t.ouvrir(self.base + "/ok/fichier", 99)

    def test_lecture_arretee_a_la_limite(self):
        # Contrôler la longueur après avoir tout lu ne suffit pas : le site doit rester avec
        # l'essentiel du corps sur les bras, ce qui prouve que la lecture s'est arrêtée.
        self.serveur.fini = threading.Event()
        with self.assertRaisesRegex(ValueError, "trop volumineuse"):
            t.ouvrir(self.base + "/ok/enorme", 1000)
        self.assertTrue(self.serveur.fini.wait(30))
        self.assertLess(self.serveur.envoyes, ENORME // 2)


class TestTailleAnnoncee(unittest.TestCase):
    def test_taille_annoncee_excessive_refusee_avant_lecture(self):
        appels = []

        def lire(url):
            appels.append(url)
            return json.dumps({"hdri": {"2k": {"hdr": {
                "url": "https://dl.polyhaven.org/a_2k.hdr", "size": t.TAILLE_MAX + 1, "md5": ""}}}}).encode()

        with tempfile.TemporaryDirectory() as dossier, self.assertRaisesRegex(ValueError, "taille"):
            t.telecharger({"id": "a", "genre": "hdri"}, Path(dossier).resolve(), lire)
        self.assertEqual(len(appels), 1)

    def test_lecture_bornee_a_la_taille_annoncee(self):
        limites = []

        def lire(url, limite=None):
            if "/files/" in url:
                return json.dumps({"hdri": {"2k": {"hdr": description("a_2k.hdr", b"dix octets")}}}).encode()
            limites.append(limite)
            if limite is not None:
                raise ValueError("réponse trop volumineuse")
            return b"x" * 1000

        with tempfile.TemporaryDirectory() as dossier:
            sortie = Path(dossier).resolve()
            with self.assertRaisesRegex(ValueError, "trop volumineuse"):
                t.telecharger({"id": "a", "genre": "hdri"}, sortie, lire)
            self.assertEqual(limites, [len(b"dix octets")])
            self.assertEqual(list(sortie.rglob("*")), [])

    def test_adresses_reelles_limitees_a_poly_haven(self):
        self.assertEqual(t.AUTORISEES, ("https://api.polyhaven.com/", "https://dl.polyhaven.org/",
                                        "https://dl.polyhaven.com/"))
        for url in ("http://dl.polyhaven.org/a.jpg", "https://dl.polyhaven.org.exemple.org/a.jpg",
                    "https://api.polyhaven.com@exemple.org/", "file:///etc/passwd"):
            with self.assertRaisesRegex(ValueError, "hôte inattendu"):
                t.ouvrir(url)


if __name__ == "__main__":
    unittest.main()
