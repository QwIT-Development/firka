import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

enum ClassIcon {
  mathematics,
  grammar,
  literature,
  history,
  geography,
  art,
  physics,
  music,
  pe,
  chemistry,
  biology,
  env,
  religion,
  economics,
  it,
  code,
  networking,
  theatre,
  film,
  electricalEngineering,
  mechanicalEngineering,
  technika,
  dance,
  philosophy,
  erettsegi,
  ofo,
  diligence,
  attitude,
  language,
  linux,
  database,
  applications,
  project,
  tourism,
  career,
  // Food, for the vocational subjects of catering schools
  pastry,
  cooking,
  bakery,
  hospitality,
  coffee,
  wine,
  meat,
  nutrition,
  pizza,
  burger,
  ramen,
  icecream,
  cookie,
  egg,
  fish,
}

Map<ClassIcon, RegExp> _descriptors = {
  ClassIcon.mathematics: RegExp(r'mate(k|matika)'),
  ClassIcon.grammar: RegExp(r'magyar nyelv|nyelvtan'),
  ClassIcon.literature: RegExp(r'irodalom'),
  ClassIcon.history: RegExp(r'tor(i|tenelem)'),
  ClassIcon.geography: RegExp(r'foldrajz'),
  ClassIcon.art: RegExp(r'rajz|muvtori|muveszet|vizualis'),
  ClassIcon.physics: RegExp(r'fizika'),
  ClassIcon.music: RegExp(r'^enek|zene|szolfezs|zongora|korus'),
  ClassIcon.pe: RegExp(r'^tes(i|tneveles)|sport|edzeselmelet'),
  ClassIcon.chemistry: RegExp(r'kemia'),
  ClassIcon.biology: RegExp(r'biologia'),
  ClassIcon.env: RegExp(
    r'kornyezet|termeszet ?(tudomany|ismeret)|hon( es nep)?ismeret',
  ),
  ClassIcon.religion: RegExp(r'(hit|erkolcs)tan|vallas|etika|bibliaismeret'),
  ClassIcon.economics: RegExp(r'penzugy|gazdasag'),
  ClassIcon.applications: RegExp(
    r'asztali(?!\s*tenisz)|mob(il)?[\.\s]*(alk|fejl|app|prog)|szoftver\s*(fejl|teszt|alk)|software\s*dev',
  ),
  ClassIcon.it: RegExp(r'informatika|szoftver|iroda|digitalis|(^|\s)ikt(\s|$)'),
  ClassIcon.code: RegExp(r'prog|alkalmazas'),
  ClassIcon.networking: RegExp(r'halozat'),
  ClassIcon.theatre: RegExp(r'szinhaz'),
  ClassIcon.film: RegExp(r'film|media'),
  // After IT, so "IKT a vendeglatasban" stays IT, and before engineering,
  // so "elelmiszeripar" is food and not its "ipar"
  ClassIcon.pastry: RegExp(r'cukrasz|sutemeny|torta|desszert'),
  ClassIcon.cooking: RegExp(r'szakacs|fozes|konyha|gasztronom|etelkeszit'),
  ClassIcon.bakery: RegExp(r'(^|\s)pek|sutoipar|kenyer'),
  ClassIcon.hospitality: RegExp(r'vendeglat|vendegter|pincer|felszolgal'),
  ClassIcon.coffee: RegExp(r'kave|barista'),
  ClassIcon.wine: RegExp(r'boraszat|szolesz|sommelier'),
  ClassIcon.meat: RegExp(r'hentes|husipar'),
  ClassIcon.nutrition: RegExp(r'elelmiszer|taplalkoz|dietetika'),
  ClassIcon.tourism: RegExp(r'turiszt|turizmus|szallas|idegenforgalom'),
  ClassIcon.career: RegExp(r'munkavallaloi ismeret|palyaorientacio|karrier'),
  ClassIcon.electricalEngineering: RegExp(r'elektro(tech)?nika'),
  ClassIcon.mechanicalEngineering: RegExp(r'gepesz|mernok|ipar'),
  ClassIcon.technika: RegExp(r'technika'),
  ClassIcon.dance: RegExp(r'tanc'),
  ClassIcon.philosophy: RegExp(r'filozofia'),
  ClassIcon.erettsegi: RegExp(r'erettsegi'),
  ClassIcon.ofo: RegExp(r'osztaly(fonoki|kozosseg)|kozossegi|neveles'),
  ClassIcon.diligence: RegExp(r'szorgalom'),
  ClassIcon.attitude: RegExp(r'magatartas'),
  ClassIcon.language: RegExp(
    r'angol|nemet|francia|olasz|orosz|spanyol|latin|kinai|idegen|(ideg(en)?|id)[\.\s-]*ny|munkavallaloi?.*(ideg|id|nyelv)|szakmai.*ny|nyelv',
  ),
  ClassIcon.linux: RegExp(r'linux'),
  ClassIcon.database: RegExp(r'adatbazis.*'),
  ClassIcon.project: RegExp(r'projekt'),
};

Map<ClassIcon, Uint8List> _iconMap = {
  ClassIcon.mathematics: Majesticon.calculatorSolid,
  ClassIcon.grammar: Majesticon.bookSolid,
  ClassIcon.literature: Majesticon.bookOpenSolid,
  ClassIcon.history: Majesticon.compass2Solid,
  ClassIcon.geography: Majesticon.globeEarth2Solid,
  ClassIcon.art: Majesticon.editPen2Solid,
  ClassIcon.physics: Majesticon.atom2Solid,
  ClassIcon.music: Majesticon.musicNoteSolid,
  ClassIcon.pe: Majesticon.pulseSolid,
  ClassIcon.chemistry: Majesticon.testTubeFilledSolid,
  ClassIcon.biology: Majesticon.covidSolid,
  ClassIcon.env: Majesticon.leaf3AngledSolid,
  ClassIcon.religion: Majesticon.churchSolid,
  ClassIcon.economics: Majesticon.coinsSolid,
  ClassIcon.it: Majesticon.laptopSolid,
  ClassIcon.code: Majesticon.curlyBracesSolid,
  ClassIcon.networking: Majesticon.cloudSolid,
  ClassIcon.theatre: Majesticon.presentationPlaySolid,
  ClassIcon.film: Majesticon.videoSolid,
  ClassIcon.electricalEngineering: Majesticon.lightningBoltSolid,
  ClassIcon.mechanicalEngineering: Majesticon.settingsCogSolid,
  ClassIcon.technika: Majesticon.ruler2Solid,
  ClassIcon.dance: Majesticon.pinwheelSolid,
  ClassIcon.philosophy: Majesticon.lightbulbShineSolid,
  ClassIcon.erettsegi: Majesticon.awardSolid,
  ClassIcon.ofo: Majesticon.usersSolid,
  ClassIcon.diligence: Majesticon.clipboardCheckSolid,
  ClassIcon.attitude: Majesticon.userSolid,
  ClassIcon.language: Majesticon.tooltipsSolid,
  ClassIcon.linux: Majesticon.robotSolid,
  ClassIcon.database: Majesticon.dataSolid,
  ClassIcon.applications: Majesticon.monitorSolid,
  ClassIcon.project: Majesticon.presentationSolid,
  ClassIcon.tourism: Majesticon.suitcaseSolid,
  ClassIcon.career: Majesticon.briefcaseSolid,
};

ClassIcon? getIconTypeByName(String subjectName) {
  ClassIcon? icon;

  final normalized = subjectName
      .toLowerCase()
      .replaceAll("ö", "o")
      .replaceAll("ü", "u")
      .replaceAll("ó", "o")
      .replaceAll("ő", "o")
      .replaceAll("ú", "u")
      .replaceAll("é", "e")
      .replaceAll("á", "a")
      .replaceAll("ű", "u")
      .replaceAll("í", "i");

  for (var desc in _descriptors.entries) {
    if (desc.value.hasMatch(normalized)) {
      icon = desc.key;

      break;
    }
  }

  return icon;
}

ClassIcon? getIconType(SubjectCacheModel subject) {
  return getIconTypeByName(subject.name);
}

/// Majesticons has hardly any food, so those come from Material icons.
const _materialIconMap = <ClassIcon, IconData>{
  ClassIcon.pastry: Icons.cake,
  ClassIcon.cooking: Icons.soup_kitchen,
  ClassIcon.bakery: Icons.bakery_dining,
  ClassIcon.hospitality: Icons.room_service,
  ClassIcon.coffee: Icons.local_cafe,
  ClassIcon.wine: Icons.wine_bar,
  ClassIcon.meat: Icons.kebab_dining,
  ClassIcon.nutrition: Icons.restaurant,
  ClassIcon.pizza: Icons.local_pizza,
  ClassIcon.burger: Icons.lunch_dining,
  ClassIcon.ramen: Icons.ramen_dining,
  ClassIcon.icecream: Icons.icecream,
  ClassIcon.cookie: Icons.cookie,
  ClassIcon.egg: Icons.egg,
  ClassIcon.fish: Icons.set_meal,
};

/// The Material icon of a food subject, null for the rest.
IconData? getMaterialIconData(ClassIcon? icon) => _materialIconMap[icon];

/// A subject the names do not match gets a question mark.
Uint8List getIconData(ClassIcon? icon) {
  return _iconMap[icon] ?? Majesticon.questionCircleSolid;
}
