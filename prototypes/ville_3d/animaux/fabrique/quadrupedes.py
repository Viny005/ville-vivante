"""Chien des rues et chèvre naine : os, volumes et couleurs."""
import numpy as np
from volume import Sculpture

OS = ["bassin", "rein", "poitrail", "cou", "tete", "machoire", "queue1", "queue2", "queue3", "oreille_g", "oreille_d"]
for _m in ("av", "ar"):
    for _c in ("g", "d"):
        OS += [f"{_m}_haut_{_c}", f"{_m}_milieu_{_c}", f"{_m}_canon_{_c}", f"{_m}_pied_{_c}"]

CHIEN = dict(
    bassin=(-.215, 0, .468), rein=(-.09, 0, .478), poitrail=(.05, 0, .47), cou=(.205, 0, .475), tete=(.335, 0, .632),
    machoire=(.37, 0, .605), queue1=(-.268, 0, .475), queue2=(-.345, 0, .525), queue3=(-.375, 0, .61), queue_fin=(-.325, 0, .675),
    oreille=(.345, .042, .690), oreille_fin=(.345, .072, .765),
    av=[(.185, .055, .385), (.145, .062, .288), (.158, .058, .118), (.170, .058, .035), (.215, .058, .014)],
    ar=[(-.205, .055, .425), (-.125, .068, .285), (-.262, .062, .142), (-.238, .060, .035), (-.195, .060, .014)])


def chien():
    j = CHIEN
    s = Sculpture(OS, .003)
    # Tronc maigre : poitrine profonde, ventre relevé, reins étroits.
    s.oeuf("poitrail", (.085, 0, .395), (.165, .075, .118), .03, tangage=-6)
    s.oeuf("poitrail", (.175, 0, .415), (.075, .066, .095), .03)
    s.boudin("poitrail", (.03, 0, .458), (.17, 0, .468), .050, .052, .03)
    s.oeuf("rein", (-.07, 0, .425), (.135, .060, .070), .04, tangage=8)
    s.boudin("rein", (-.17, 0, .468), (.02, 0, .458), .040, .046, .03, large=1.1)
    s.oeuf("bassin", (-.195, 0, .435), (.082, .062, .064), .04, tangage=12)
    # Cou et tête.
    s.boudin("cou", (.185, 0, .445), (.325, 0, .625), .066, .047, .035, large=.82)
    s.boudin("cou", (.215, 0, .405), (.330, 0, .590), .050, .034, .03, large=.85)
    s.oeuf("tete", (.355, 0, .650), (.066, .050, .050), .02, tangage=-8)
    s.paire("oeuf", "tete", (.360, .028, .632), (.045, .026, .034), .018)          # joues
    s.boudin("tete", (.400, 0, .635), (.488, 0, .606), .033, .0225, .022, large=.86)     # chanfrein
    s.oeuf("tete", (.489, 0, .604), (.024, .019, .019), .010)
    s.paire("oeuf", "tete", (.397, .024, .657), (.018, .012, .010), .010)          # arcades
    s.paire("oeuf", "tete", (.470, .012, .596), (.036, .010, .016), .008)          # babines
    s.boudin("machoire", (.372, 0, .604), (.470, 0, .577), .023, .0135, .010, large=.95)
    s.paire("boudin", "tete", (.508, .010, .589), (.405, .031, .597), .0030, .0030, .004, creux=True)  # bouche
    s.oeuf("tete", (.513, 0, .612), (.0105, .0125, .0095), .004, role=2)              # truffe
    s.paire("oeuf", "tete", (.5225, .0062, .6115), (.0045, .0028, .0030), .002, creux=True)
    s.paire("oeuf", "tete", (.4045, .0300, .6475), (.0135, .0090, .0085), .005, creux=True)   # orbites
    # Oreilles demi-dressées, pointe cassée vers l'avant.
    s.pavillon("oreille", (.340, .031, .676), (.338, .074, .736), (1, .5, .1), .026, creux=.45, pli=.034)
    # Queue relevée en faucille.
    s.corde([("queue1", (-.240, 0, .455)), ("queue1", (-.290, 0, .490)), ("queue2", j["queue2"]), ("queue3", j["queue3"]), ("queue3", (-.358, 0, .660)), ("queue3", (-.312, 0, .682))],
            [.030, .0205, .0165, .0150, .0125, .0060], fondu=.025)
    # Membre antérieur.
    a = j["av"]
    s.paire("oeuf", "av_haut", (.168, .050, .400), (.040, .021, .078), .025, tangage=-24)
    s.cordes([("av_haut", (.178, .054, .380)), ("av_haut", (.152, .061, .310)), ("av_milieu", (.147, .061, .268)), ("av_milieu", (.153, .059, .190)),
              ("av_milieu", (.158, .058, .135)), ("av_canon", (.160, .058, .112)), ("av_canon", (.165, .058, .070)), ("av_canon", a[3])],
             [.036, .031, .0245, .0160, .0140, .0152, .0128, .0135], fondu=.022, large=.86)
    s.paire("oeuf", "av_milieu", (.128, .061, .296), (.013, .0095, .015), .012)      # coude
    # Membre postérieur : cuisse forte, jarret saillant.
    r = j["ar"]
    s.paire("oeuf", "ar_haut", (-.180, .050, .388), (.070, .028, .090), .03, tangage=-28)
    s.cordes([("ar_haut", (-.182, .050, .385)), ("ar_haut", (-.150, .062, .325)), ("ar_milieu", (-.137, .066, .286)), ("ar_milieu", (-.172, .066, .240)),
              ("ar_milieu", (-.222, .063, .188)), ("ar_milieu", (-.256, .061, .152)), ("ar_canon", (-.262, .061, .128)), ("ar_canon", (-.250, .060, .078)), ("ar_canon", r[3])],
             [.052, .040, .0310, .0270, .0170, .0145, .0138, .0125, .0130], fondu=.025, large=.72)
    s.paire("boudin", "ar_haut", (-.225, .052, .345), (-.190, .062, .265), .026, .015, .03, large=.7)   # arrière de cuisse
    s.paire("boudin", "ar_milieu", (-.200, .062, .245), (-.268, .061, .160), .0105, .0060, .014)   # tendon
    s.paire("oeuf", "ar_canon", (-.270, .061, .150), (.0105, .0095, .0135), .010)
    for m, p in (("av", a), ("ar", r)):
        x, y = p[3][0], p[3][1]
        s.paire("oeuf", f"{m}_pied", (x + .014, y, .021), (.027, .0195, .0165), .010)
        for k, dx in ((-.0128, .026), (-.0043, .033), (.0043, .033), (.0128, .026)):    # doigts
            s.paire("oeuf", f"{m}_pied", (x + dx, y + k, .0125), (.0150, .0060, .0115), .0045)
            s.paire("boudin", f"{m}_pied", (x + dx + .011, y + k, .009), (x + dx + .018, y + k, .0045), .0020, .0010, .0015, role=3)
    yeux = [dict(os="tete", c=(.4030, .0272, .6480), r=.0104, vers=(.62, .74, .18))]
    return s, j, yeux


CHEVRE = dict(
    bassin=(-.215, 0, .435), rein=(-.09, 0, .455), poitrail=(.05, 0, .455), cou=(.190, 0, .455), tete=(.315, 0, .610),
    machoire=(.330, 0, .578), queue1=(-.292, 0, .462), queue2=(-.325, 0, .500), queue3=(-.338, 0, .530), queue_fin=(-.338, 0, .560),
    oreille=(.300, .043, .625), oreille_fin=(.275, .125, .610),
    av=[(.165, .070, .360), (.125, .076, .270), (.140, .068, .140), (.146, .066, .048), (.168, .066, .016)],
    ar=[(-.205, .066, .395), (-.135, .080, .275), (-.238, .070, .165), (-.226, .068, .048), (-.205, .068, .016)])


def chevre():
    j = CHEVRE
    s = Sculpture(OS, .003)
    # Tronc en tonneau, ventre rond et plus bas à l'arrière.
    s.oeuf("poitrail", (.070, 0, .372), (.160, .098, .120), .04)
    s.oeuf("rein", (-.070, 0, .358), (.165, .122, .122), .05, tangage=5)
    s.boudin("poitrail", (.0, 0, .438), (.150, 0, .440), .052, .050, .04, large=.95)
    s.boudin("rein", (-.200, 0, .425), (.0, 0, .438), .050, .050, .04, large=1.15)
    s.oeuf("bassin", (-.212, 0, .398), (.080, .076, .068), .05, tangage=12)
    s.paire("oeuf", "bassin", (-.205, .052, .446), (.024, .016, .014), .025)         # hanches
    s.boudin("cou", (.160, 0, .420), (.300, 0, .598), .070, .042, .04, large=.75)
    s.boudin("cou", (.185, 0, .375), (.312, 0, .570), .050, .030, .035, large=.75)
    # Tête en coin, chanfrein droit, barbiche.
    s.oeuf("tete", (.325, 0, .622), (.058, .040, .043), .02, tangage=-25)
    s.boudin("tete", (.350, 0, .605), (.432, 0, .535), .034, .0225, .024, large=.80)
    s.paire("oeuf", "tete", (.340, .018, .590), (.044, .019, .030), .018, tangage=-38)
    s.oeuf("tete", (.434, 0, .528), (.0225, .0190, .0190), .010, tangage=-38, role=0)
    s.paire("oeuf", "tete", (.347, .028, .633), (.016, .010, .010), .010, tangage=-30)
    s.boudin("machoire", (.335, 0, .575), (.418, 0, .507), .020, .0125, .012, large=.85)
    s.paire("boudin", "tete", (.450, .008, .510), (.392, .022, .530), .0022, .0022, .003, creux=True)
    s.paire("oeuf", "tete", (.4500, .0095, .5300), (.0055, .0024, .0030), .002, tangage=-50, creux=True)
    s.paire("oeuf", "tete", (.3535, .0315, .6165), (.0140, .0080, .0085), .005, tangage=-20, creux=True)
    s.boudin("machoire", (.400, 0, .505), (.396, 0, .440), .0125, .0030, .012, large=.7, role=4)   # barbiche
    # Oreilles couchées sur le côté.
    s.pavillon("oreille", (.300, .030, .634), (.272, .128, .612), (.85, .1, .45), .020, creux=.5)
    # Cornes arquées vers l'arrière, annelées.
    arc = [(.322, .0165, .652), (.311, .0200, .680), (.293, .0245, .703), (.270, .0300, .716), (.247, .0355, .718)]
    ray = [.0112, .0100, .0082, .0058, .0024]
    for i in range(4):
        s.paire("boudin", "tete", arc[i], arc[i + 1], ray[i], ray[i + 1], .004, large=.85, role=3)
    for i in range(9):
        t = i / 9 * 3.2
        k, f = int(t), t % 1
        c = np.array(arc[k]) * (1 - f) + np.array(arc[k + 1]) * f
        d = np.array(arc[k + 1]) - np.array(arc[k])
        d /= np.linalg.norm(d)
        q = ray[k] * (1 - f) + ray[k + 1] * f
        s.paire("boudin", "tete", c - d * .0008, c + d * .0008, q * 1.08, q * 1.08, .003, large=.85, role=3)
    s.corde([("queue1", (-.265, 0, .440)), ("queue1", j["queue1"]), ("queue2", j["queue2"]), ("queue3", j["queue3"]), ("queue3", j["queue_fin"])],
            [.026, .0185, .0160, .0130, .0050], fondu=.025, large=1.4)
    a, r = j["av"], j["ar"]
    s.paire("oeuf", "av_haut", (.148, .064, .385), (.045, .025, .082), .03, tangage=-22)
    s.cordes([("av_haut", (.155, .068, .365)), ("av_haut", (.132, .075, .295)), ("av_milieu", (.128, .075, .250)), ("av_milieu", (.135, .071, .195)),
              ("av_milieu", (.139, .069, .158)), ("av_canon", (.141, .068, .136)), ("av_canon", (.143, .067, .095)), ("av_canon", a[3])],
             [.038, .033, .0255, .0180, .0165, .0175, .0132, .0140], fondu=.022, large=.88)
    s.paire("oeuf", "ar_haut", (-.190, .066, .345), (.070, .032, .088), .035, tangage=-22)
    s.cordes([("ar_haut", (-.185, .064, .345)), ("ar_haut", (-.155, .074, .300)), ("ar_milieu", (-.148, .077, .268)), ("ar_milieu", (-.182, .075, .228)),
              ("ar_milieu", (-.222, .071, .188)), ("ar_canon", (-.237, .070, .158)), ("ar_canon", (-.232, .069, .100)), ("ar_canon", r[3])],
             [.052, .040, .0310, .0250, .0165, .0165, .0135, .0140], fondu=.03, large=.78)
    s.paire("boudin", "ar_haut", (-.245, .064, .335), (-.205, .072, .255), .026, .014, .03, large=.7)
    s.paire("oeuf", "ar_canon", (-.246, .070, .172), (.0110, .0105, .0145), .010)
    for m, p in (("av", a), ("ar", r)):
        x, y = p[3][0], p[3][1]
        s.paire("oeuf", f"{m}_pied", (x + .003, y, .043), (.0165, .0165, .0150), .008)
        for k in (-.0082, .0082):       # sabot fendu
            s.paire("boudin", f"{m}_pied", (x + .005, y + k, .030), (x + .014, y + k, .010), .0088, .0098, .0025, large=.82, role=3)
            s.paire("oeuf", f"{m}_pied", (x - .016, y + k * .8, .040), (.0045, .0040, .0060), .003, role=3)
    yeux = [dict(os="tete", c=(.3520, .0285, .6170), r=.0102, vers=(.35, .92, .10))]
    return s, j, yeux
