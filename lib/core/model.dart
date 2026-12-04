// Core game model. Pure Dart: no Flutter imports, so every rule is unit-testable
// and the whole state round-trips through JSON for save/load.

// ─── Enumerations ─────────────────────────────────────────────────────────────

enum Background { vanguardConscript, civicOfficer, medtechSpecialist, xenodataAnalyst }

/// Departure conditions double as the difficulty setting.
enum Departure { vektaraStation, kavethTransit, dustholdOutpost }

enum Species { chithari, vyrathi, kethAri, solune }

enum Skill { combat, tech, medical, diplomacy, science }

enum CrewStatus { citizen, civilian }

/// Ship stations. One crew member per station; each grants a per-jump bonus.
enum Duty { security, navigation, medical, engineering, science }

/// Ship systems that can be knocked offline by hazards and repaired.
enum ShipSystem { engines, sensors, lifeSupport, weapons }

enum Upgrade { hullPlating, driveCore, medBay, crewQuarters, weaponsArray, sensorSuite }

enum Resource { hull, fuel, oxygen, rations, credits, ammo, medicine, salvage }

/// Commander-level stats that decisions can move.
enum Stat { resolve, empathy, authority, reputation, insight, tension }

enum MissionStatus { active, completed, failed }

extension ResourceInfo on Resource {
  int get max => switch (this) {
        Resource.credits => 9999,
        Resource.salvage => 999,
        _ => 100,
      };
  String get label => switch (this) {
        Resource.hull => 'Hull',
        Resource.fuel => 'Fuel',
        Resource.oxygen => 'Life Support',
        Resource.rations => 'Rations',
        Resource.credits => 'Credits',
        Resource.ammo => 'Munitions',
        Resource.medicine => 'Med Supplies',
        Resource.salvage => 'Salvage',
      };
}

extension StatInfo on Stat {
  String get label => switch (this) {
        Stat.resolve => 'Resolve',
        Stat.empathy => 'Empathy',
        Stat.authority => 'Authority',
        Stat.reputation => 'Accord Standing',
        Stat.insight => 'Insight',
        Stat.tension => 'Crew Tension',
      };
  int get min => this == Stat.reputation ? -100 : 0;
}

extension SkillInfo on Skill {
  String get label => switch (this) {
        Skill.combat => 'Combat',
        Skill.tech => 'Engineering',
        Skill.medical => 'Medical',
        Skill.diplomacy => 'Diplomacy',
        Skill.science => 'Science',
      };
}

extension SpeciesInfo on Species {
  String get label => switch (this) {
        Species.chithari => 'Chithari',
        Species.vyrathi => 'Vyrathi',
        Species.kethAri => "Keth'ari",
        Species.solune => 'Solune',
      };
}

extension DutyInfo on Duty {
  String get label => switch (this) {
        Duty.security => 'Security',
        Duty.navigation => 'Helm',
        Duty.medical => 'Medical',
        Duty.engineering => 'Engineering',
        Duty.science => 'Science',
      };
  String get effect => switch (this) {
        Duty.security => 'Crew tension −2 every jump.',
        Duty.navigation => 'Jumps cost 1 less fuel.',
        Duty.medical => 'Crew trauma −3 every jump; injured crew recover faster. Uses 2 med supplies per jump while anyone needs care.',
        Duty.engineering => 'Hull +2 every jump.',
        Duty.science => 'Scans grant +3 Insight; +1 knowledge of every species per jump.',
      };
  Skill get skill => switch (this) {
        Duty.security => Skill.combat,
        Duty.navigation => Skill.tech,
        Duty.medical => Skill.medical,
        Duty.engineering => Skill.tech,
        Duty.science => Skill.science,
      };
}

extension ShipSystemInfo on ShipSystem {
  String get label => switch (this) {
        ShipSystem.engines => 'Engines',
        ShipSystem.sensors => 'Sensors',
        ShipSystem.lifeSupport => 'Life Support',
        ShipSystem.weapons => 'Weapons',
      };
  String get damagedEffect => switch (this) {
        ShipSystem.engines => 'Jumps cost +2 fuel.',
        ShipSystem.sensors => 'System scans unavailable.',
        ShipSystem.lifeSupport => 'Life support drains twice as fast.',
        ShipSystem.weapons => 'Combat checks −15%.',
      };
}

extension UpgradeInfo on Upgrade {
  String get label => switch (this) {
        Upgrade.hullPlating => 'Hull Plating',
        Upgrade.driveCore => 'Drive Core',
        Upgrade.medBay => 'Med Bay',
        Upgrade.crewQuarters => 'Crew Quarters',
        Upgrade.weaponsArray => 'Weapons Array',
        Upgrade.sensorSuite => 'Sensor Suite',
      };
  String get effect => switch (this) {
        Upgrade.hullPlating => 'Hull damage reduced 15% per level.',
        Upgrade.driveCore => 'Jump fuel cost −1 per level.',
        Upgrade.medBay => 'Medical checks +8% per level; trauma heals faster.',
        Upgrade.crewQuarters => 'Morale +1 per jump per level; trust losses reduced 20% per level.',
        Upgrade.weaponsArray => 'Combat checks +8% per level.',
        Upgrade.sensorSuite => 'Science checks +8% per level; scans earn +10 credits of survey data per level.',
      };
  static int cost(int currentLevel) => switch (currentLevel) { 0 => 30, 1 => 60, _ => 100 };
}

extension BackgroundInfo on Background {
  String get label => switch (this) {
        Background.vanguardConscript => 'Vanguard Conscript',
        Background.civicOfficer => 'Civic Officer',
        Background.medtechSpecialist => 'Medtech Specialist',
        Background.xenodataAnalyst => 'Xenodata Analyst',
      };
  String get description => switch (this) {
        Background.vanguardConscript =>
          'Front-line infantry who earned citizenship the hard way. The crew respects you; civilians fear you a little.',
        Background.civicOfficer =>
          'A political officer of the Accord. Strong command presence and Accord trust, but the civilians assume you report on them.',
        Background.medtechSpecialist =>
          'A field surgeon. The crew opens up to you, and you feel every loss more keenly.',
        Background.xenodataAnalyst =>
          'An intelligence analyst who has read the classified files on alien species. You start knowing more than you should.',
      };
  List<String> get perks => switch (this) {
        Background.vanguardConscript => ['+20 Resolve', '+10 Authority', '+15 Munitions', 'Combat checks +5%'],
        Background.civicOfficer => ['+25 Authority', '+15 Accord Standing', '−10 Empathy', '+30 Credits'],
        Background.medtechSpecialist => ['+25 Empathy', '+20 Med Supplies', '−5 Resolve', 'Medical checks +5%'],
        Background.xenodataAnalyst => ['+15 knowledge, all species', '+10 Empathy', 'Science checks +5%'],
      };
  Skill get bonusSkill => switch (this) {
        Background.vanguardConscript => Skill.combat,
        Background.civicOfficer => Skill.diplomacy,
        Background.medtechSpecialist => Skill.medical,
        Background.xenodataAnalyst => Skill.science,
      };
}

extension DepartureInfo on Departure {
  String get label => switch (this) {
        Departure.vektaraStation => 'Standard Refit',
        Departure.kavethTransit => 'Rushed Departure',
        Departure.dustholdOutpost => 'Battle-Scarred',
      };
  String get difficulty => switch (this) {
        Departure.vektaraStation => 'STANDARD',
        Departure.kavethTransit => 'HARD',
        Departure.dustholdOutpost => 'VETERAN',
      };
  String get description => switch (this) {
        Departure.vektaraStation =>
          "The Meridian left Vektara Station's dry dock fully supplied. Discipline is high, and so is the propaganda.",
        Departure.kavethTransit =>
          'You shared supplies with the evacuees at New Kaveth Transit and left in a hurry. Rations are short and the crew is already on edge.',
        Departure.dustholdOutpost =>
          'The Meridian limped out of Dusthold Outpost after the raid that recovered the core. The hull is scarred and fuel is low, but the crew is hardened.',
      };
  List<String> get conditions => switch (this) {
        Departure.vektaraStation => ['Fuel 90', 'Rations 80', 'Hull 85'],
        Departure.kavethTransit => ['Rations 50', 'Crew Tension 40', '+10 Med Supplies'],
        Departure.dustholdOutpost => ['Hull 65', 'Fuel 60', '+20 Munitions', '+15 Salvage', '+10 Resolve'],
      };
}

// ─── Crew ─────────────────────────────────────────────────────────────────────

class CrewMember {
  final String id;
  int loyalty; // shown as Trust
  int fear; // shown as Stress
  int hope; // shown as Morale
  int trauma;
  Map<Skill, int> skills;
  bool alive;
  bool injured;
  Duty? duty;
  int lastTalkDay;
  int xp;

  /// Ids of the decision reactions this crew member remembers, newest last.
  List<String> memories;

  CrewMember({
    required this.id,
    this.loyalty = 60,
    this.fear = 20,
    this.hope = 65,
    this.trauma = 0,
    Map<Skill, int>? skills,
    this.alive = true,
    this.injured = false,
    this.duty,
    this.lastTalkDay = 0,
    this.xp = 0,
    List<String>? memories,
  })  : skills = skills ?? {for (final s in Skill.values) s: 25},
        memories = memories ?? [];

  int skill(Skill s) => skills[s] ?? 0;

  bool get active => alive;

  String get trustLabel {
    if (loyalty >= 80) return 'Devoted';
    if (loyalty >= 60) return 'Loyal';
    if (loyalty >= 40) return 'Uneasy';
    if (loyalty >= 20) return 'Resentful';
    return 'Mutinous';
  }

  String get moraleLabel {
    if (hope >= 70) return 'High';
    if (hope >= 45) return 'Steady';
    if (hope >= 25) return 'Low';
    return 'Breaking';
  }

  String get stressLabel {
    if (fear < 25) return 'Calm';
    if (fear < 50) return 'Tense';
    if (fear < 75) return 'Strained';
    return 'Overwhelmed';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'loyalty': loyalty,
        'fear': fear,
        'hope': hope,
        'trauma': trauma,
        'skills': {for (final e in skills.entries) e.key.name: e.value},
        'alive': alive,
        'injured': injured,
        'duty': duty?.name,
        'lastTalkDay': lastTalkDay,
        'xp': xp,
        'memories': memories,
      };

  factory CrewMember.fromJson(Map<String, dynamic> j) => CrewMember(
        id: j['id'] as String,
        loyalty: j['loyalty'] as int,
        fear: j['fear'] as int,
        hope: j['hope'] as int,
        trauma: j['trauma'] as int,
        skills: {
          for (final e in (j['skills'] as Map).entries) Skill.values.byName(e.key as String): e.value as int,
        },
        alive: j['alive'] as bool,
        injured: j['injured'] as bool? ?? false,
        duty: j['duty'] == null ? null : Duty.values.byName(j['duty'] as String),
        lastTalkDay: j['lastTalkDay'] as int? ?? 0,
        xp: j['xp'] as int? ?? 0,
        memories: List<String>.from(j['memories'] as List? ?? const []),
      );
}

// ─── Records kept for the journal ─────────────────────────────────────────────

class MissionProgress {
  MissionStatus status;
  int step;
  int startedDay;
  MissionProgress({this.status = MissionStatus.active, this.step = 0, this.startedDay = 0});

  Map<String, dynamic> toJson() => {'status': status.name, 'step': step, 'startedDay': startedDay};
  factory MissionProgress.fromJson(Map<String, dynamic> j) => MissionProgress(
        status: MissionStatus.values.byName(j['status'] as String),
        step: j['step'] as int,
        startedDay: j['startedDay'] as int? ?? 0,
      );
}

class DecisionRecord {
  final String sceneId;
  final String optionId;
  final int day;
  final int chapter;
  final String title;
  final String choice;
  final String summary;
  final bool? checkPassed;

  const DecisionRecord({
    required this.sceneId,
    required this.optionId,
    required this.day,
    required this.chapter,
    required this.title,
    required this.choice,
    required this.summary,
    this.checkPassed,
  });

  Map<String, dynamic> toJson() => {
        'sceneId': sceneId,
        'optionId': optionId,
        'day': day,
        'chapter': chapter,
        'title': title,
        'choice': choice,
        'summary': summary,
        'checkPassed': checkPassed,
      };
  factory DecisionRecord.fromJson(Map<String, dynamic> j) => DecisionRecord(
        sceneId: j['sceneId'] as String,
        optionId: j['optionId'] as String,
        day: j['day'] as int,
        chapter: j['chapter'] as int,
        title: j['title'] as String,
        choice: j['choice'] as String,
        summary: j['summary'] as String,
        checkPassed: j['checkPassed'] as bool?,
      );
}

enum LogKind { story, mission, discovery, crew, ship, warning }

class LogEntry {
  final int day;
  final LogKind kind;
  final String text;
  const LogEntry(this.day, this.kind, this.text);
  Map<String, dynamic> toJson() => {'day': day, 'kind': kind.name, 'text': text};
  factory LogEntry.fromJson(Map<String, dynamic> j) =>
      LogEntry(j['day'] as int, LogKind.values.byName(j['kind'] as String), j['text'] as String);
}

// ─── Game state ───────────────────────────────────────────────────────────────

class GameState {
  static const int saveVersion = 1;

  String commanderName;
  String callsign;
  Background background;
  Departure departure;

  int day;
  int chapter;
  int xp;

  Map<Resource, int> resources;
  Map<Stat, int> stats;
  Map<Species, int> knowledge;
  Map<Upgrade, int> upgrades;
  Set<ShipSystem> damaged;
  List<CrewMember> crew;
  Map<String, int> items;
  Set<String> flags;
  Map<String, int> counters;
  Map<String, MissionProgress> missions;
  List<DecisionRecord> decisions;
  List<LogEntry> log;
  Set<String> discoveries;
  Set<String> seenScenes;
  List<String> pendingScenes;
  List<String> pendingDialogues;
  List<String> afterJump;

  // Navigation
  String location;
  Set<String> visited;
  Set<String> scanned;
  Set<String> revealedExtra;
  Set<String> travelledLanes;
  Set<String> blockedLanes;

  int rngState;
  int jumps;
  int criticalStreak;
  int lastEventJump;
  String? endingId;
  String? lossReason;

  GameState({
    required this.commanderName,
    this.callsign = '',
    required this.background,
    required this.departure,
    this.day = 1,
    this.chapter = 1,
    this.xp = 0,
    Map<Resource, int>? resources,
    Map<Stat, int>? stats,
    Map<Species, int>? knowledge,
    Map<Upgrade, int>? upgrades,
    Set<ShipSystem>? damaged,
    List<CrewMember>? crew,
    Map<String, int>? items,
    Set<String>? flags,
    Map<String, int>? counters,
    Map<String, MissionProgress>? missions,
    List<DecisionRecord>? decisions,
    List<LogEntry>? log,
    Set<String>? discoveries,
    Set<String>? seenScenes,
    List<String>? pendingScenes,
    List<String>? pendingDialogues,
    List<String>? afterJump,
    this.location = 'vektara',
    Set<String>? visited,
    Set<String>? scanned,
    Set<String>? revealedExtra,
    Set<String>? travelledLanes,
    Set<String>? blockedLanes,
    this.rngState = 1,
    this.jumps = 0,
    this.criticalStreak = 0,
    this.lastEventJump = 0,
    this.endingId,
    this.lossReason,
  })  : resources = resources ?? {for (final r in Resource.values) r: 0},
        stats = stats ?? {for (final s in Stat.values) s: 0},
        knowledge = knowledge ?? {for (final s in Species.values) s: 0},
        upgrades = upgrades ?? {for (final u in Upgrade.values) u: 0},
        damaged = damaged ?? {},
        crew = crew ?? [],
        items = items ?? {},
        flags = flags ?? {},
        counters = counters ?? {},
        missions = missions ?? {},
        decisions = decisions ?? [],
        log = log ?? [],
        discoveries = discoveries ?? {},
        seenScenes = seenScenes ?? {},
        pendingScenes = pendingScenes ?? [],
        pendingDialogues = pendingDialogues ?? [],
        afterJump = afterJump ?? [],
        visited = visited ?? {},
        scanned = scanned ?? {},
        revealedExtra = revealedExtra ?? {},
        travelledLanes = travelledLanes ?? {},
        blockedLanes = blockedLanes ?? {};

  // ── Accessors ──
  int res(Resource r) => resources[r] ?? 0;
  void setRes(Resource r, int v) => resources[r] = v.clamp(0, r.max);
  int stat(Stat s) => stats[s] ?? 0;
  void setStat(Stat s, int v) => stats[s] = v.clamp(s.min, 100);
  int upgrade(Upgrade u) => upgrades[u] ?? 0;
  int itemCount(String id) => items[id] ?? 0;
  bool hasItem(String id) => itemCount(id) > 0;
  int counter(String id) => counters[id] ?? 0;

  bool get isOver => endingId != null || lossReason != null;

  List<CrewMember> get aliveCrew => crew.where((c) => c.alive).toList();
  CrewMember? crewById(String id) {
    for (final c in crew) {
      if (c.id == id) return c;
    }
    return null;
  }

  bool crewAboard(String id) => crewById(id)?.alive ?? false;

  double get avgLoyalty {
    final a = aliveCrew;
    if (a.isEmpty) return 0;
    return a.fold<int>(0, (s, c) => s + c.loyalty) / a.length;
  }

  double get avgMorale {
    final a = aliveCrew;
    if (a.isEmpty) return 0;
    return a.fold<int>(0, (s, c) => s + c.hope) / a.length;
  }

  double get avgStress {
    final a = aliveCrew;
    if (a.isEmpty) return 0;
    return a.fold<int>(0, (s, c) => s + c.fear) / a.length;
  }

  CrewMember? onDuty(Duty d) {
    for (final c in crew) {
      if (c.alive && c.duty == d) return c;
    }
    return null;
  }

  int get totalUpgrades => upgrades.values.fold(0, (a, b) => a + b);

  /// Command rating (1-5) from experience. Each level adds +2% to every check.
  int get rank {
    const thresholds = [0, 120, 300, 520, 800];
    var r = 1;
    for (var i = 0; i < thresholds.length; i++) {
      if (xp >= thresholds[i]) r = i + 1;
    }
    return r;
  }

  static const rankTitles = ['Lieutenant Commander', 'Commander', 'Senior Commander', 'Captain', 'Commodore'];
  String get rankTitle => rankTitles[rank - 1];
  int get xpForNextRank {
    const thresholds = [120, 300, 520, 800];
    return rank >= 5 ? xp : thresholds[rank - 1];
  }

  void addLog(LogKind kind, String text) {
    log.add(LogEntry(day, kind, text));
    if (log.length > 300) log.removeAt(0);
  }

  /// Deterministic RNG so reloading a save cannot reroll a skill check.
  int nextRandom(int maxExclusive) {
    rngState = (rngState * 1103515245 + 12345) & 0x7fffffff;
    return rngState % maxExclusive;
  }

  static String laneKey(String a, String b) {
    final p = [a, b]..sort();
    return '${p[0]}-${p[1]}';
  }

  // ── JSON ──
  Map<String, dynamic> toJson() => {
        'version': saveVersion,
        'commanderName': commanderName,
        'callsign': callsign,
        'background': background.name,
        'departure': departure.name,
        'day': day,
        'chapter': chapter,
        'xp': xp,
        'resources': {for (final e in resources.entries) e.key.name: e.value},
        'stats': {for (final e in stats.entries) e.key.name: e.value},
        'knowledge': {for (final e in knowledge.entries) e.key.name: e.value},
        'upgrades': {for (final e in upgrades.entries) e.key.name: e.value},
        'damaged': damaged.map((e) => e.name).toList(),
        'crew': crew.map((c) => c.toJson()).toList(),
        'items': items,
        'flags': flags.toList(),
        'counters': counters,
        'missions': {for (final e in missions.entries) e.key: e.value.toJson()},
        'decisions': decisions.map((d) => d.toJson()).toList(),
        'log': log.map((l) => l.toJson()).toList(),
        'discoveries': discoveries.toList(),
        'seenScenes': seenScenes.toList(),
        'pendingScenes': pendingScenes,
        'pendingDialogues': pendingDialogues,
        'afterJump': afterJump,
        'location': location,
        'visited': visited.toList(),
        'scanned': scanned.toList(),
        'revealedExtra': revealedExtra.toList(),
        'travelledLanes': travelledLanes.toList(),
        'blockedLanes': blockedLanes.toList(),
        'rngState': rngState,
        'jumps': jumps,
        'criticalStreak': criticalStreak,
        'lastEventJump': lastEventJump,
        'endingId': endingId,
        'lossReason': lossReason,
      };

  factory GameState.fromJson(Map<String, dynamic> j) {
    Map<E, int> enumMap<E extends Enum>(List<E> values, Object? raw) => {
          for (final v in values) v: 0,
          for (final e in ((raw as Map?) ?? const {}).entries)
            if (values.any((v) => v.name == e.key)) values.byName(e.key as String): e.value as int,
        };
    Set<String> strSet(Object? raw) => Set<String>.from((raw as List?) ?? const []);
    return GameState(
      commanderName: j['commanderName'] as String,
      callsign: j['callsign'] as String? ?? '',
      background: Background.values.byName(j['background'] as String),
      departure: Departure.values.byName(j['departure'] as String),
      day: j['day'] as int,
      chapter: j['chapter'] as int,
      xp: j['xp'] as int? ?? 0,
      resources: enumMap(Resource.values, j['resources']),
      stats: enumMap(Stat.values, j['stats']),
      knowledge: enumMap(Species.values, j['knowledge']),
      upgrades: enumMap(Upgrade.values, j['upgrades']),
      damaged: {for (final n in (j['damaged'] as List? ?? const [])) ShipSystem.values.byName(n as String)},
      crew: [for (final c in j['crew'] as List) CrewMember.fromJson(Map<String, dynamic>.from(c as Map))],
      items: Map<String, int>.from(j['items'] as Map? ?? const {}),
      flags: strSet(j['flags']),
      counters: Map<String, int>.from(j['counters'] as Map? ?? const {}),
      missions: {
        for (final e in (j['missions'] as Map? ?? const {}).entries)
          e.key as String: MissionProgress.fromJson(Map<String, dynamic>.from(e.value as Map)),
      },
      decisions: [
        for (final d in j['decisions'] as List? ?? const []) DecisionRecord.fromJson(Map<String, dynamic>.from(d as Map)),
      ],
      log: [for (final l in j['log'] as List? ?? const []) LogEntry.fromJson(Map<String, dynamic>.from(l as Map))],
      discoveries: strSet(j['discoveries']),
      seenScenes: strSet(j['seenScenes']),
      pendingScenes: List<String>.from(j['pendingScenes'] as List? ?? const []),
      pendingDialogues: List<String>.from(j['pendingDialogues'] as List? ?? const []),
      afterJump: List<String>.from(j['afterJump'] as List? ?? const []),
      location: j['location'] as String,
      visited: strSet(j['visited']),
      scanned: strSet(j['scanned']),
      revealedExtra: strSet(j['revealedExtra']),
      travelledLanes: strSet(j['travelledLanes']),
      blockedLanes: strSet(j['blockedLanes']),
      rngState: j['rngState'] as int? ?? 1,
      jumps: j['jumps'] as int? ?? 0,
      criticalStreak: j['criticalStreak'] as int? ?? 0,
      lastEventJump: j['lastEventJump'] as int? ?? 0,
      endingId: j['endingId'] as String?,
      lossReason: j['lossReason'] as String?,
    );
  }
}
