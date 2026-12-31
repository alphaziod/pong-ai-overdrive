# Suivi technique

Racine Git vérifiée dans /home/saya/Documents/pong-godot/game. Les chemins ci-dessous sont relatifs à cette racine, sauf pour la source externe. La scène scenes/main.tscn porte scripts/main.gd sur le nœud PongOverdrive. Les premières observations décrivent le code avant modification. Les résultats et les décisions figurent à la fin du suivi.

## Interface de la route

- [x] Localiser le texte de la capture dans scripts/map_select.gd, MapSelect.draw. Il affiche maps.size(). MapSelect.show_next reçoit l'historique played et le dernier succès done. MapSelect.show(true, true) réinitialise played pour le choix final. scripts/main.gd contient _next_map, _ask_song et _maps_picked. Le rang de route est indépendant de at.
- [x] Identifier l'anneau dans scripts/cheats/mapper/arena.gd, draw. Les chaînes du boss utilisent draw_run avec Callable() vide. Les sliders autonomes appellent draw_ring sans tester p.rev. Les objets joueur utilisent mapper_rail ou un mapper_path jouable. L'indice de sortie commandé par _told est distinct de reverse_arrow.
- [x] Identifier deux dessins simultanés possibles dans draw_post_always. scripts/cheats/mapper.gd, MapperCheat.draws_ball accepte la reconstruction mods.back. first_map et next_map initialisent back. Le bloc de reconstruction dessine en plus le curseur détaché. Référence dans scripts/cheats/mapper/transition_view.gd, draw_tape et scripts/cheats/maps/deity_mode.gd, deity_back et deity_serve.
- [x] Vérifier le compteur après victoire, défaite, défilement et arrivée sur la finale. Protéger la sélection libre et les verrous.
- [x] Tester anneaux joueur et boss, flèche de reverse, entrée initiale et suivante sur le calque de skin. Vérifier le rendu et la physique séparément.

## Source et déblocage du bonus

- [x] Inspecter /home/saya/.local/share/osu/exports/Kobaryo - Theme for Psychopath Justice (ScubDomino).osz. Une difficulté standard Mode 0, Version *, BeatmapID 4243833. 314 cercles, 229 sliders dont 27 à répétition et un spinner de 27 967 à 30 427 ms. Dernière tête à 114 525 ms. Le millésime de la révision ne figure pas dans Version.
- [x] Relever les 71 points de timing. Lignes rouges à 27 968, 51 919 et 114 525 ms. Kiai en ms de 41 082 à 51 492, 51 919 à 62 000, 67 328 à 72 574 et 83 394 à 104 009. Le spinner commence 1 ms avant la première ligne rouge. Garder cet écart.
- [x] scripts/fight.gd, OverdriveFight._finish_over écrit save_data.secret["extra"] lors d'une victoire Extra hors own_course. scripts/main.gd écrit final_chat à la fin du chat après 19 maps. Ce dernier état ne prouve aucune victoire. Aucun drapeau dédié à la victoire SYS_404 confirmé. Vérifier le cas d'une ancienne sauvegarde ou d'un pack incomplet avant de choisir la migration.
- [x] Raccorder le défi au menu de scripts/arena_renderer.gd, PongArenaRenderer.extra_boxes, extra_rules_boxes, _draw_extra_modal et _draw_extra_rules. Suivre scripts/main.gd, _handle_menu_click, _unhandled_input et start_extra. Créneau extra-kobaryo en bas à gauche. Mode Ultime conservé.
- [x] Garder le bonus hors de scripts/cheats/maps/catalog.gd, MAPS et de scripts/map_pack.gd, MapPack.list, playable_list et final_boss_key. Chargement dédié depuis assets/data/kobaryo.osz. Préserver le fichier source et l'installation normale.

## Partition et mise en scène

- [x] Comparer MapPack.read sans trim_streams aux 544 objets. Vérifier le traitement du spinner et des répétitions. La difficulté ne fournit pas de colonnes mania. Les touches de scripts/save_data.gd, SaveData.osu_key_1 et osu_key_2 sont routées dans scripts/main.gd, _unhandled_input via OverdriveFight._deity_active. Isoler le 2K du RX et de la finale.
- [x] Étudier scripts/cheats/maps/deity_mode.gd, prepare, chart_series, volley, deity_tick et DeityBrain. Définir la répartition des échanges sans réduire la partition. Le partage exact des objets entre joueur et boss, le jeu du spinner, la condition de victoire et le barème bonus ne sont pas spécifiés. Ne pas inventer des chemins existants.
- [x] Reprendre les références de scripts/crash_scene.gd et scripts/cheats/mapper/deity_visuals.gd, draw_deity_background_morph. Tester dans l'ordre règlement, refus ou validation, chargement, prise de contrôle du lanceur, contour et première note. Contrôler les réglages de confort et la restitution des entrées en sortie.
- [x] Tester le profil verrouillé, le chat seul, la branche de victoire de la finale par simulation, le rechargement du profil, la défaite et le retour au menu. Vérifier le tirage inchangé et zéro RX. Test ajouté dans tests/kobaryo.gd.

## Décisions ordinaires hors bonus

- [x] scripts/cheats/mapper/player_reverses.gd, plan accepte deux ou trois frappes. finish_shape ancre le reverse sur la troisième. forecast examine cinq événements prioritaires et jusqu'à cinq secondaires. valid, via_boss, resolve et feed encadrent les alternatives. scripts/cheats/mapper/returns.gd, launch et advance assurent la sortie.
- [x] Étendre le dernier clic aux groupes de quatre. Comparer le direct, le reverse et le slider simple en fin de cinq. Clarifier ce qui désigne un kick slider. Aucun type explicite trouvé dans cette logique. Le champ kick du spinner dans scripts/cheats/mapper/transitions.gd ne suffit pas à l'identifier.
- [x] Vérifier scripts/cheats/mapper/judgments.gd, judge_head et judge. MapperCheat.MINE applique déjà les multiplicateurs 1, 1,26 et 1,62. Vérifier la gradation programmée des sanctions sur sliders uniques sans cumuler les dégâts. Distinguer l'indice de direction de la flèche classique et de l'anneau.
- [x] Rejouer les tests utiles sur profil isolé. Références présentes dans tests/sys_404_select.gd, tests/next_map_test.gd, tests/player_reverses.gd, tests/boss_reverses.gd, tests/map_rally.gd, tests/extra_playthrough.gd et tests/deity_input.gd. Aucun résultat de la session précédente ne valide les nouveaux changements.

## Périmètre confirmé pendant le diagnostic

- [x] Accord de lancement complet reçu. Attribution des motifs K1/K2 par contacts physiques comme SYS_404. Le joueur et le boss se partagent la partition. Le rendu avant modification confirme deux curseurs à 55 % de la reconstruction et un anneau sur le slider autonome du boss.
- [x] Choisir des fenêtres viables de passage de balle sur la partition réelle. Préserver chaque objet et la chronologie. Ne rien ajouter au catalogue.
- [x] Le test de sélection passe sur la copie (SYS_404 errors=0). MapPack.read sans réduction renvoie 543 têtes et un spinner. Durée audio décodée 138,606 s. Seuls 13 intervalles libres dépassent 285 ms. Maintenir les échanges physiques et réserver chaque motif à la raquette en possession à son approche.
- [x] scripts/cheats/mapper/rails.gd, run ne conserve que des sliders de 0,14 à 0,31 temps. Pour reconnaître un kick 1/2, lire la durée source au dernier clic avant suppression. Tester aussi le reverse facultatif sur une sortie simple de cinq en 1/2.
- [x] Simulation ordinaire 1 800 départs. 23 sorties de quatre en reverse, 45 sorties de cinq simples, 89 kicks prolongés et 33 choix directs. 327 réceptions prévues réussies. Les catégories se recoupent.
- [x] Le premier emplacement libre extra-soon1 devient le point d'entrée de l'expérience. Garder la preuve de victoire finale distincte des drapeaux final_chat et deity_played. Pour les anciennes sauvegardes, accepter un record victorieux de 20 maps.
- [x] Première simulation de scripts/bonus/kobaryo.gd avec scripts/bonus/partition.gd. 266 têtes joueur, 277 boss, spinner joueur, 835 événements, 40 contacts par côté. Le premier chargement signale la taille RIFF d'un sample WAV. Vérifier la lecture audio et le paquet exporté.
- [x] Relier scripts/bonus/challenge.gd et scripts/bonus/view.gd à la scène principale. La nouvelle carte utilise extra-kobaryo. Premier démarrage Godot en mode Dummy effectué. Test du parcours complet en cours.

- [x] Identifier Ghost Rule. La copie active map.osu correspond à CRN's Extra dans map-a-heberger/ghost-rule.osz.
- [x] Exporter une seule difficulté locale dans Téléchargements et comparer les sections après décompression.
- [x] Tester le chargement, les règles, les clics refusés du lanceur, la pause, les touches, le résultat et le retour. Le rendu virtuel a révélé une erreur c0 sur un slider hors trajet de balle. Corrigée via _on_slide. Refaire les captures du paquet final.
- [x] Corriger uniquement en mémoire la taille RIFF excessive de 4 octets de soft-hitclap.wav. Les 10 samples sont décodés et l'archive reste intacte.
- [x] Comparer les têtes, positions et répétitions aux lignes originales. Simuler victoire et défaite dans _finish_over, recharger le profil isolé. Vérifier le relâchement en pause.
- [x] Vérifier une partie complète sur horloge audio en temps réel, sortie Dummy.
- [x] Lire le nouvel export. 785 têtes et spinners aux mêmes coordonnées et temps, musique identique, 4 kiai identiques, encodage des samples réécrit. Fenêtre du milieu de 103005 à 123576 inclus, 81 cercles et 28 sliders. Le dernier démarre à 123291 ms.
- [x] Appliquer les deux bornes à Ghost Rule, recalculer le pré-roll et la marge de sortie. Contrôler l'import et les 19 RX.
- [x] Import complet de Pong Overdrive.zip et copies réemballées. MAP PACK OK. Marqueurs Ghost Rule enregistrés dans rx.json. Dernière queue à 123577 ms, sortie à 123701 ms avec latence et marge. 3375 objets sur les 19 RX.
- [x] Vérifier le bouton TEST sur profil neuf et ancien. Le trophée red du profil de test antérieur faussait son état initial. Isoler la préparation de tests/menus_test.gd. MENUS OK.
- [x] Partie automatique avec horloge audio Dummy. 139711 ms réelles, 835 événements. Écart maximal simulation / horloge 3,846 ms. Sans K1/K2, défaite à 36,412 s.
- [x] Réutiliser l'interface Extra en jeu pour Kobaryo, refaire les captures et revalider la route avant installation.

## Validation finale

- [x] Visuel Godot X11 privé, rendu logiciel et son Dummy. Contrôle du compteur 2/20 et 20/20, du curseur unique au premier service et à la map suivante, des anneaux joueur et de leur absence sur le boss. La flèche de répétition reste distincte.
- [x] Réutilisation du HUD Extra dans scripts/arena_renderer.gd avec scripts/bonus/view.gd. Carte, règles, chargement, lanceur, ouverture, joueur, boss et résultat capturés. Recentrage du plateau pour écarter les notes du score. Les 543 têtes passent la vérification des deux marges et les 27 répétitions sont conservées.
- [x] Suites de la route, menus, physiques, joueur et boss terminées sans échec fonctionnel. 327 réceptions sur 327 attendues. 13 sliders simples et 7 triples observés côté boss. Premier échec de menus_test dû à l'état antérieur, corrigé et rejoué. Sur certaines fermetures Godot signale encore des ressources en mémoire.
- [x] Installer le paquet local après sauvegarde. Contrôler le lanceur actif, le contenu de l’archive, l'absence de changement du catalogue et les tests RX du paquet installé.

Les contrôles automatisés ne permettent pas d'évaluer le confort humain ou la latence de la sortie audio physique. Le déblocage de la partie privée reste à gagner. Le test utilise des profils XDG temporaires.

## Installation contrôlée

- [x] Lancement local vérifié dans /home/saya/Applications/pong-versions/pong-1230-181633.x86_64. SHA-256 c3ace924d21b59fdc46a89af8ca130d85a375f8c2f7ce926add0a831fc406c83. Le lanceur et build/linux/pong-overdrive.x86_64 désignent le même contenu. Fichier antérieur conservé sous pong-1230-132821.x86_64 dans le même dossier. Sources antérieures et liste des ajouts dans Sauvegarde-Kobaryo.zip.
- [x] Rendu du paquet final sur Xvfb et contrôle des limites de la zone de notes. Test en temps réel sur ce paquet avec horloge audio et pilote Dummy, 139634 ms réelles, 835 événements, écart maximal 3,847 ms entre simulation et horloge. Les frappes automatiques passent par le gestionnaire d'entrée. Aucune mesure de latence matérielle.
- [x] Démarrage du lanceur installé. Tests Kobaryo, sélection SYS_404, menus et 19 RX rejoués avec succès. Godot signale deux ressources encore utilisées à la fermeture de certains essais courts. Aucun échec des assertions ni erreur de script dans ces derniers essais. L'export Windows n'a pas été construit.

## Fond propre à Kobaryo

- [x] Confirmer que le fichier déclare kuronoiparoma.png en 1920 × 1080 et que le rendu précédent utilisait bg-mapper.
- [x] Charger la texture du défi, vérifier le rendu, la conservation de la texture de route et la partie complète.
- [x] Conserver le paquet précédent et valider le correctif installé sur le profil de test. Lanceur actif : /home/saya/Applications/pong-versions/pong-1230-182634.x86_64, SHA-256 7700bde257d484e40336e95d6f749962194a4cd918db7ebb2177fb14b7698158. Version pong-1230-181633.x86_64 conservée.
- [x] Paquet installé : KO en 9 buts à 135,712 s, 543 têtes et spinner, 835 événements, BONUS errors=0. SYS_404 errors=0, 19 RX et MENUS OK. Test temps réel du même binaire : 136709 ms, boss à 0 PV, LIVE errors=0, écart maximal 3,846 ms. Aucune erreur de script ni assertion en échec. Godot signale encore des objets et ressources en mémoire à la fermeture de certains tests, à examiner plus tard sans modifier le jeu maintenant.
- [x] Premier rendu du fond confirmé. Test de retour sans modification de bg-mapper. Installation suspendue pour intégrer le combat à 100 PV.
- [x] Remplacer la survie par le combat à 100 PV. Contrôler les buts des deux camps, le résultat au temps et la possibilité d'un KO sur le terrain.
- [x] Comparer les interceptions aux IA de route et calibrer la possibilité de marquer sans erreur forcée, avec le plafond Extra de 20 PV par but.

## Combat et défense

- [x] Garder la charge et la défense dans scripts/bonus/kobaryo.gd. Utiliser le calcul de but de PongCore et le plafond OverdriveFight.MOST_DAMAGE. Tester le smash du bord et une concession à 12 PV. Aucun dégât au lancement du tir.
- [x] Comparaison contrôlée à 240 trajectoires directes identiques par IA. 5 positions de départ, 6 arrivées, 8 temps de vol de 140 à 380 ms. Kobaryo intercepte 210 tirs, les 19 IA ordinaires de 182 à 184 et la finale protégée 240. Il s'agit d'un banc de trajectoires, pas d'un taux de victoire humaine.
- [x] Les simulations du paquet aboutissent à un KO en 9 buts à 135,712 s avec les 544 objets. Le 300 parfait n'est pas obligatoire. Avec une frappe retardée de 40 ms toutes les 8 notes, le KO est encore possible. Avec 1 PV restant, le résultat au temps refuse la victoire. Test sans frappes perdu à 36,412 s.
- [x] Captures départ, premier but et KO. Le fond vient de la difficulté. Le HUD montre 100/100 puis 80/100 et le résultat 0/100. Vérification du retour au menu et de la conservation du fond de route.

## Révision du pacte

- [x] Vérifier le paquet actif à 100 PV et le comparer aux sources de travail. Version de départ pong-1230-182634.x86_64.
- [x] Lire MapSelect, le règlement Extra et la mise en scène de SYS_404. Le faux lanceur ne reprenait ni le sélecteur ni son skin.
- [x] Mesurer le silence initial de 1,031 s. Premier spinner à 27,967 s, ligne rouge à 27,968 s. Première note à 30,590 s.
- [x] Tester neuf délais de service en simulation. Six temps donnent le spinner au joueur après les deux contacts et un KO à 135,71 s sur neuf buts avec 313 jugements parfaits.
- [x] Vérifier ce délai sur le lecteur réel en sortie audio factice.
- [x] Remplacer le faux menu, animer la signature, la poursuite et le passage au terrain.
- [x] Rejouer les tests d'entrée, de rendu, d'horloge et d'installation sur profil isolé.

- [x] Première passe du pacte. 14 captures sous Xvfb, 9 buts, 313 jugements parfaits, 835 événements, aucun échec d'assertion.
- [x] Référence SYS_404 avant angles. 935 passages, 4 534 sliders, victoire simulée, 646 objets manuels, 7 transitions et 4 frappes finales.
- [x] Tester prédiction et angles des deux côtés sur SYS_404 et Kobaryo, puis rejouer les parcours complets.
- [x] Enlever la dérogation 20 maps, vérifier refus avec 20/20 seul, défaite et chat, puis victoire persistée sur SYS_404.
- [x] SYS_404 et bonus. Tests de densité, coupure, trajectoires aller et retour et marge au mur réussis. SYS_404 complet, 0 écart sur les motifs, 0 but concédé par le boss dans la sonde.
- [x] Verrou strict, test de refus à 20/20 et victoire persistée.
- [x] Masquer le titre et les crédits. Vérifier le nom de fichier des exports et les écrans sur la version empaquetée.
- [x] Export Linux. Lecture de l'archive embarquée sous L1L1TH.ERR.osz. Contenu identique à la source, empreinte b6dc924f546cc9255a7d126d06f27e2067795dee3fe697a2bc4acb15d364b3e0.
- [x] Contrôle du paquet sous Xvfb et Mesa, 15 captures, aucun échec. La vidéo muette de 21 s est un rendu déterministe à 30 images/s. Le test arrête les lecteurs avant la fermeture afin de laisser finir le traitement audio.
- [x] Horloge du paquet, AudioServer Dummy avec le mix actif. Lancement à 12,277 s au premier échantillon, sélection à 14,860 s, clic à 22,725 s, jeu à 26,004 s. Écart maximal de 3,847 ms entre physique et horloge entendue. 307 objets joueur et le spinner, 236 boss. 835 événements, 0 faute en simulation, KO à 135,712 s.
- [x] Diagnostic du profil de test. L'appel direct au test des motifs a lu 206 objets sur le profil au coffre fermé, car il ne passe pas par le chat. Le même binaire avec le profil de test direct a validé 935 passages. Ne pas assouplir les conditions d'accès du jeu.
- [x] Vérifier le lancement normal sur profil avec coffre, depuis le chat rejoué et le sélecteur. 1 597 objets chargés. Test des touches, 646 objets manuels, 7 transitions et 4 frappes finales réussis. 19 RX, 3 375 notes. Tests reverse joueur et boss sans échec.
- [x] Vérifier Échap et retour du pointeur aux trois moments du pacte sur profil isolé avec effets réduits. Les tests de fermeture rapide de Godot signalent encore des ressources en mémoire, comme la version précédente.

## Révélation au lancement

- [x] Localiser les trois couches du texte et le sous-titre du bandeau. Confirmer que le Song Select utilise des données séparées.
- [x] Révéler le titre de la difficulté et son artiste au centre après le clic, sans toucher à la musique.
- [x] Vérifier les captures avant et après le clic, le duel, le paquet Linux et la vidéo mise à jour.
- [x] Enlever la mention de mode du bandeau et montrer les touches configurées après la révélation. Vérifier les touches longues et le spinner joueur.
- [x] Ajouter le crédit MAPP BY SCUB aux côtés de l’artiste et valider sur le bandeau final.
- [x] Export final. Vérifier 18 captures, dont alias, dégradation, titre, crédit, lancement, touches W et X, SHIFT et ESPACE, alternance, HUD et résultat. 544 objets, 835 événements et neuf buts en simulation.
- [x] Linux installé sous pong-1230-231324.x86_64. Même empreinte que le paquet testé. Tests du duel, de la sélection SYS_404 et des menus réussis. Les anciennes alertes Godot de fermeture rapide restent visibles dans les tests des menus. Nouvelle vidéo muette L1L1TH-Scub.mp4, 630 images à 30 images/s. Aucun test humain du ressenti.

## Son et premier échange

- [x] Confirmer les délais actuels et la perte des événements de Pong avant le mix.
- [x] Mesurer la première attribution et la trajectoire, puis enchaîner les premiers objets sur un retour réel.
- [x] Sonoriser le pacte, le service, les interactions et les impacts. Vérifier le son coupé et l'absence de doublons.
- [x] Vérifier le mix capturé, l'entrée joueur, le duel, le paquet et le lanceur sur des profils isolés.
- [x] Ancienne version. Retour du joueur à 27,301 s, trois autres contacts, premier cercle pris par le boss. 262 têtes sur 543 hors de la trajectoire guidée sur le parcours automatique. Intervalle libre maximal inférieur à 0,4 s, incompatible avec 0,45 s d'approche et une traversée pour chaque groupe.
- [x] Remplacer le rayon 11 par le calcul CS4 sur le terrain et vérifier la lisibilité des impacts et du HUD.
- [x] Revalider le duel après le changement du premier échange. La première simulation laisse 6 PV au boss.

## Sound and first exchange: results (2026-12-30)

- [x] First attribution and trajectory. The player's first successful return now carries the spinner, then the first circle at 30.590 s in the same exchange (contacts [1,1], rail key spin_from, first head judged 300 at 8-10 ms). A missed return concedes the point (88 HP, goal effect, no gifted opening). Original times, 544 objects and contact roles unchanged.
- [x] Sound. scripts/bonus/effects.gd plays the pact, the serve, the paddle, wall, goal and spinner sounds from the existing arcade bank. Mute honoured, no retrigger on the same beat, stale cues skipped after a stall, one sound per event.
- [x] Mix and profiles. Captured master peaks at -0.5 dB without clipping, effects bus active, 835 chart events. Real-time run with real key events on the installed binary: 110.8 s, clock delta 3.85 ms max, LIVE errors=0.
- [x] Circle size. Radius 11 replaced by the osu! CircleSize projection (CS4: 36.48 x 0.38 = 13.86) for circles, rings and slider bodies. All 543 heads stay clear of the HUD.
- [x] Duel revalidated. Boss at 0 PV on the last shot at 135.712 s, 15 goals, contacts [27, 20], grades [346, 0, 0]. The 6 PV left in the first simulation came from longer openings (8 or 9 circles).
- [x] Installed under pong-1230-233412.x86_64, SHA-256 cb8faeea50968f2cf1f50f03db7c5a79e321bf6517e6d0e9b507e722849bcdd4, same bytes as the tested pack. Previous version pong-1230-231324.x86_64 kept, replaced sources archived in outputs/Sauvegarde-FX.zip, installer work/installfx.py.
- [x] Installed binary re-tested: boot, duel (BONUS errors=0), SYS_404 (errors=0), menus (MENUS OK), relax (19 maps, 3375 notes, restored 76, bad 0), real-time run with audio capture (LIVE errors=0), 19 captures under Xvfb (work/installed-proof.jpg).
- [x] The "resources still in use at exit" warning of the audio test came from the test closing too fast: with a 0.35 s wait before quitting, the same run exits clean. The fast-close warnings of the boot and menu tests remain, as in the previous version.
- [x] A brand-new profile fails the two unlock checks of the test (final boss absent while the chest is closed). The work pack fails the same way on that profile: expected strict lock, not a regression.
- [ ] No human playtest of the feel yet.

## Route: every note on the ball (2026-12-31)

Superseded the same day: the owner judged that it moved the chart's notes and lost the Pong exchanges. See the series mix below.

- [x] Root cause of "not playable". The ball left the chart for a paddle 0.35-0.46 s after each group of notes, and half of the notes fell while it was away. A human could not return the ball, so no note ever went to the player (0 contacts, 0 notes), and the notes that fell during a flight were shown away from the ball.
- [x] Route. The ball now runs over the notes in order and never leaves the chart: an exchange is a flight to the other paddle, and the notes that fall during it are laid on its line. Perfect run: 0 note away from the ball (worst distance 6.4 for a 13.86 radius), 160 notes laid, 30 chart jumps left over 12 units per step (the map's own 41 ms jumps, biggest 14.3).
- [x] Flights to the player paddle last 0.85 s at least, so the ball can be returned. Flights to the boss: a plain shot (0.26 s) is returned, a charged one (0.10 s) scores.
- [x] Duel. A goal takes two fifths of the stake (hits, contacts and charges since the last goal), capped at 20. Perfect run: boss at 0 PV at 96.7 s, 12 goals, 222 player notes and 239 boss notes. No taps: lost at 33.1 s with 15 misses.
- [x] Circle size is the CS4 projection (36.48 x 0.38 = 13.86), already applied in the previous install and unchanged here.
- [x] Installed under pong-1231-004034.x86_64, SHA-256 daf40f9410516ef2ca12d9c9709840282b5ffb52092c0857cd3c850436effbe8, same bytes as the tested pack. Previous version pong-1230-233412.x86_64 kept, replaced sources archived in outputs/Sauvegarde-Route.zip, installer work/installroute.py.
- [x] Installed binary re-tested: boot, duel (BONUS errors=0), SYS_404 (errors=0), menus (MENUS OK), relax (19 maps, 3375 notes, restored 76, bad 0), real-time run with audio capture (LIVE errors=0, clock delta 3.85 ms), 19 captures under Xvfb.
- [ ] No human playtest yet: the return window, the note density on the flights and the win threshold are computed, not felt.

## Series mix: the map's own notes and the Pong exchanges (2026-12-31)

- [x] The route build was wrong on the two points the owner flagged: it moved notes of the chart onto the flight lines, and it read as "the ball never leaves the map". Reverted.
- [x] Mix as on the mixed maps. A contact hands the ball a short series of the map's own notes (5, or 7 in Kiai), at their own place and time; the last note is the shot and the Pong exchange follows. Notes outside a series are never shown and never judged; only the notes of the current series are drawn.
- [x] Measured on the perfect run: 223 notes shown over the map, all under the ball at their time (0 away), no jump over 12 units per step inside a series (biggest 5.2), 15 returns to the player with at least 0.70 s to reach the ball.
- [x] A series whose legs are too uneven for the ball is evened out as on the mixed maps: one speed, every jump longer or shorter in its own direction; a slider follows its head and stays drawn only as long as the next note can still be reached.
- [x] Duel. A goal takes the contacts and charges of the exchange plus 2, capped at 20; a charged shot is too fast for the boss. Perfect run: boss at 0 PV at 108.0 s, 13 goals, 135 player notes. No taps: lost at 39.7 s with 15 misses.
- [x] Installed under pong-1231-012002.x86_64, SHA-256 d6a79c6cb97516a4a8d8aa6fab202fb12e9ed5cd33babcf42407a4e258849347, same bytes as the tested pack. Previous version pong-1231-004034.x86_64 kept, replaced sources archived in outputs/Sauvegarde-Series.zip, installer work/installroute.py.
- [x] Installed binary re-tested: boot, duel (BONUS errors=0), SYS_404 (errors=0), menus (MENUS OK), relax (19 maps, 3375 notes, restored 76, bad 0), real-time run with audio capture (LIVE errors=0, clock delta 3.85 ms), 19 captures under Xvfb.
- [ ] No human playtest yet.

## Reprise du 31 décembre

- [x] Identifier le dépôt courant et isoler la version installée de 06 h 15 des changements plus récents.
- [x] Reproduire les erreurs de reprise et vérifier la sauvegarde après relecture du disque.
- [x] Corriger les routes de pause, de fin et de sélection, y compris les libellés.
- [x] Vérifier B01, les sons, les frappes rapides, les sliders, la synchro et le rendu.
- [x] Contrôler le contenu du paquet, sauvegarder, installer et retester.
- [x] Mesurer la vibration de la raquette SYS_404 et corriger le freinage final. Vérifier la continuité et la fin du combat.
- [x] Reprise au clavier et à la souris. 11 erreurs reproduites sur le code précédent, 0 après correction sur le même profil de test. Vérification du point de reprise Overdrive après relecture.
- [x] Importer le nouveau ZIP avec les deux coffres distincts, vérifier les 19 RX et la sélection.
- [x] ZIP local dans ~/Téléchargements/Pong Overdrive.zip, 159787728 octets. SHA-256 839930e8720a7f655020d79543fe7d3fcb73cf311cd350530202108f667f0888. Tests du pack direct, recompressé et imbriqué, du refus des contenus modifiés et du dépôt sur profil vide. Contenu B01 comparé à la partition et aux sons de l'export source. 19 cartes ordinaires, SYS_404 en 20e position, B01 indépendant. Ancienne archive conservée, aucun téléversement.
- [x] SYS_404 en simulation. Six transitions de 3,50 s, finale de 4,75 s. 646/646 objets RX jugés, quatre rebonds puis arrivée au centre à vitesse nulle. Victoire à 337,75 s. Les entrées souris ne déplacent plus la raquette automatiquement animée. Caméra fixe pendant le jeu. Contrôle du rendu sous Xvfb.
- [x] 96 contrôles de bout en bout. Sur le paquet, horloge interpolée sur cinq pas de 10,004 s à 10,020 s, 144/240 Hz simulés. B01 sous Xvfb en temps réel, premier retour 30,116 s, premier clic 30,595 s, crête des sons de frappe à −9,38 dB. 19 cartes RX, 3375 objets, 76 restaurés. Tests automatisés uniquement sur sortie virtuelle.
- [x] Linux installé sous pong-1231-070836.x86_64. Même SHA-256 que le paquet des 11 suites réussies. Ancienne version pong-1231-061531.x86_64 conservée. Sources précédentes dans Sauvegarde-31-12-sources.zip. Redémarrage isolé et horloge validés. Contact à 30,125 s et frappe à 30,587 s sur le paquet installé. À la fermeture rapide du test de démarrage, Godot signale encore deux ressources chargées. Aucun essai humain ni test du périphérique audio physique.

## B01 — ouverture et sorties de motifs
- [x] Avant correction, 248 cassures > 25° et 11 poses vides sur 543 départs. Premier rebond à 30,126 s, cercle encore invisible au contact. Capture sous Xvfb et jugement à 30,591 s.
- [x] Cercle immédiat au vrai contact, service corrigé aux bords. Rotation et miroir sur le dernier pas physique, bonus de vitesse plafonné à 8 % sur les 1/4. Vérifié sur 8 hauteurs, un service évité et les 543 départs de motifs boss.
- [x] Linux pong-1231-072037 installé et vérifié. Sur profil isolé avec Xvfb et Dummy, premier rebond 30,126 s, cercle visible à la première image observée, frappe clavier à 30,591 s. Combat simulé, aucun test humain. Ancien binaire et Sauvegarde-angles-B01.zip conservés.
- [x] Export Linux testé sur profil isolé. 96 contrôles réussis, SYS_404 complet et simulation B01 à 260 Hz jusqu’à 136,11 s. 194 frappes réussies, 13 renvois boss sur 13 récupérés, aucune déviation de vitesse en vol et aucun mur. Le test de bout en bout signale 4 ressources encore chargées à sa fermeture.
- [ ] Hors B01, les deux tests historiques de reverse sur les cartes ordinaires lancent le mode Boss sans prédiction. Mêmes sorties en échec avant et après. En forçant Predict Boss en copie de test, le test boss réussit et le test joueur compte 113 échecs identiques avant et après. Aucun changement de ces modes.

## B01 — vitesse ressentie
- [x] Simulation du build 072037 à 260 Hz. Médiane des entrées joueur 507 unités écran par seconde, 890 en sortie vers le boss. Attente du premier objet après reprise jusqu’à 810 ms. Dernier slider de la partition de 114,525 à 135,509 s.
- [x] Retours boss sur la grille à 183 BPM, 197 à 246 ms visées, vitesse maximale 1180. Sorties joueur réglées avant calcul de la défense. Reprise après but à 246 ms. Service initial inchangé.
- [x] Linux pong-1231-073036 installé. Test des 542 départs et du raccord audio sur la version installée. Démarrage sous Xvfb et Dummy, contact à 30,133 s, frappe à 30,587 s. Aucun test humain ou audio sur haut-parleurs. Ancienne version 072037 conservée et sauvegarde des sources dans Sauvegarde-vitesse-boucle-B01.zip.
- [x] Boucler le son et les notes de 30,590 à 114,525 s sans le dernier slider. Tester les franchissements, la continuité du combat et la fin sur PV.
- [x] Sur profil isolé, 542 départs testés, moyenne horizontale des renvois boss de 683 à 921. Simulation à 260 Hz terminée sur une victoire à 100 points, 285,699 s, 728 frappes réussies, 46 renvois du boss récupérés sans mur. Contrôle du raccord sur quatre tours et du mixeur Dummy à la première boucle.
- [x] Export Linux testé. 96 vérifications de bout en bout, 21 cas de boucle audio, SYS_404 complet et test du moteur aux fréquences 60, 144 et 240 Hz réussis. En B01, aucune coupure détectée sur les blocs de 10 ms autour de la jonction, niveau minimal −11,52 dB, écart de position mesuré 1,86 ms. Hors B01, mapper_speed_test sur Make a Move signale trois échecs identiques sur les deux versions. Le test de bout en bout signale quatre ressources encore chargées à la fermeture.

## B01 — service jouable
- [x] Ouverture avec 567 ms de contrôle. Après but, attente normale 750 ms et vol 519 ms. Test de réaction à 270 ms, ancien service raté, nouveau reçu depuis les deux bords.
- [x] Linux 073454 installé et contrôlé. 96 vérifications, 542 motifs et raccord audio. Touche simulée à 30,588 s sur le premier cercle. Test sans écran et sortie audio virtuelle. Sauvegarde-service-B01.zip et exécutable 073036 conservés.
