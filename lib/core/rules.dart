// Data-driven building blocks for decisions, missions and events.
//
// Content (lib/content) is written entirely with these const classes, so a new
// decision never needs new engine code — it is a list of Conditions and Effects.

import 'model.dart';

// ─── Conditions ───────────────────────────────────────────────────────────────

sealed class Cond {
  const Cond();
  bool test(GameState gs);

  /// Player-facing explanation shown on a locked option.
  String get reason;
}

class HasFlag extends Cond {
  final String flag;
  final String? why;
  const HasFlag(this.flag, [this.why]);
  @override
  bool test(GameState gs) => gs.flags.contains(flag);
  @override
  String get reason => why ?? 'Requires: $flag';
}

class NoFlag extends Cond {
  final String flag;
  final String? why;
  const NoFlag(this.flag, [this.why]);
  @override
  bool test(GameState gs) => !gs.flags.contains(flag);
  @override
  String get reason => why ?? 'Unavailable';
}

class HasItem extends Cond {
  final String item;
  final String label;
  const HasItem(this.item, this.label);
  @override
  bool test(GameState gs) => gs.hasItem(item);
  @override
  String get reason => 'Requires item: $label';
}

class CrewAboard extends Cond {
  final String crewId;
  final String name;
  const CrewAboard(this.crewId, this.name);
  @override
  bool test(GameState gs) => gs.crewAboard(crewId);
  @override
  String get reason => 'Requires $name aboard';
}

class StatAtLeast extends Cond {
  final Stat stat;
  final int value;
  const StatAtLeast(this.stat, this.value);
  @override
  bool test(GameState gs) => gs.stat(stat) >= value;
  @override
  String get reason => 'Requires ${stat.label} $value+';
}

class StatAtMost extends Cond {
  final Stat stat;
  final int value;
  const StatAtMost(this.stat, this.value);
  @override
  bool test(GameState gs) => gs.stat(stat) <= value;
  @override
  String get reason => 'Requires ${stat.label} $value or lower';
}

class ResAtLeast extends Cond {
  final Resource res;
  final int value;
  const ResAtLeast(this.res, this.value);
  @override
  bool test(GameState gs) => gs.res(res) >= value;
  @override
  String get reason => 'Requires ${res.label} $value+';
}

class KnowAtLeast extends Cond {
  final Species species;
  final int value;
  const KnowAtLeast(this.species, this.value);
  @override
  bool test(GameState gs) => (gs.knowledge[species] ?? 0) >= value;
  @override
  String get reason => 'Requires ${species.label} knowledge $value+';
}

class CounterAtLeast extends Cond {
  final String counter;
  final int value;
  final String label;
  const CounterAtLeast(this.counter, this.value, this.label);
  @override
  bool test(GameState gs) => gs.counter(counter) >= value;
  @override
  String get reason => 'Requires $label';
}

class CrewTrust extends Cond {
  final String crewId;
  final int value;
  const CrewTrust(this.crewId, this.value);
  @override
  bool test(GameState gs) {
    final c = gs.crewById(crewId);
    return c != null && c.alive && c.loyalty >= value;
  }

  @override
  String get reason => 'Requires higher trust';
}

class LoyaltyAtLeast extends Cond {
  final int value;
  const LoyaltyAtLeast(this.value);
  @override
  bool test(GameState gs) => gs.avgLoyalty >= value;
  @override
  String get reason => 'Requires average crew trust $value+';
}

class ChapterIn extends Cond {
  final int min;
  final int max;
  const ChapterIn(this.min, [this.max = 99]);
  @override
  bool test(GameState gs) => gs.chapter >= min && gs.chapter <= max;
  @override
  String get reason => 'Not available yet';
}

class MissionIs extends Cond {
  final String mission;
  final MissionStatus? status; // null = never started
  const MissionIs(this.mission, this.status);
  @override
  bool test(GameState gs) => gs.missions[mission]?.status == status;
  @override
  String get reason => 'Mission state';
}

class SystemOnline extends Cond {
  final ShipSystem system;
  const SystemOnline(this.system);
  @override
  bool test(GameState gs) => !gs.damaged.contains(system);
  @override
  String get reason => '${system.label} offline';
}

class UpgradeAtLeast extends Cond {
  final Upgrade upgrade;
  final int level;
  const UpgradeAtLeast(this.upgrade, this.level);
  @override
  bool test(GameState gs) => gs.upgrade(upgrade) >= level;
  @override
  String get reason => 'Requires ${upgrade.label} Mk.$level';
}

class All extends Cond {
  final List<Cond> conds;
  const All(this.conds);
  @override
  bool test(GameState gs) => conds.every((c) => c.test(gs));
  @override
  String get reason => conds.map((c) => c.reason).join(' · ');
  String reasonFor(GameState gs) => conds.where((c) => !c.test(gs)).map((c) => c.reason).join(' · ');
}

class AnyOf extends Cond {
  final List<Cond> conds;
  final String label;
  const AnyOf(this.conds, this.label);
  @override
  bool test(GameState gs) => conds.any((c) => c.test(gs));
  @override
  String get reason => label;
}

class NeedsRepair extends Cond {
  const NeedsRepair();
  @override
  bool test(GameState gs) => gs.damaged.isNotEmpty || gs.res(Resource.hull) < 100;
  @override
  String get reason => 'Nothing needs repair';
}

class NeedsMedical extends Cond {
  const NeedsMedical();
  @override
  bool test(GameState gs) => gs.aliveCrew.any((c) => c.injured || c.trauma > 0);
  @override
  String get reason => 'No one needs treatment';
}

class Not extends Cond {
  final Cond cond;
  final String label;
  const Not(this.cond, this.label);
  @override
  bool test(GameState gs) => !cond.test(gs);
  @override
  String get reason => label;
}

/// Explains why [c] fails right now (only the failing parts of an [All]).
String failReason(Cond c, GameState gs) => c is All ? c.reasonFor(gs) : c.reason;

// ─── Effects ──────────────────────────────────────────────────────────────────

/// A single visible consequence, rendered as a chip after a decision.
class Change {
  final String label;
  final int delta;
  final bool good;
  final bool hidden;
  const Change(this.label, this.delta, {required this.good, this.hidden = false});
  @override
  String toString() => '$label ${delta >= 0 ? '+' : ''}$delta';
}

enum Who { all, citizens, civilians }

sealed class Eff {
  const Eff();
}

class Res extends Eff {
  final Resource res;
  final int delta;
  const Res(this.res, this.delta);
}

class CrewEff extends Eff {
  final Who who;
  final String? crewId; // overrides [who] when set
  final int loyalty;
  final int fear;
  final int hope;
  final int trauma;
  const CrewEff({this.who = Who.all, this.crewId, this.loyalty = 0, this.fear = 0, this.hope = 0, this.trauma = 0});
}

class StatEff extends Eff {
  final Stat stat;
  final int delta;
  const StatEff(this.stat, this.delta);
}

class Know extends Eff {
  final Species species;
  final int delta;
  const Know(this.species, this.delta);
}

class SetFlag extends Eff {
  final String flag;
  const SetFlag(this.flag);
}

class ClearFlag extends Eff {
  final String flag;
  const ClearFlag(this.flag);
}

class AddCounter extends Eff {
  final String counter;
  final int delta;
  const AddCounter(this.counter, [this.delta = 1]);
}

class GiveItem extends Eff {
  final String item;
  final int qty;
  const GiveItem(this.item, [this.qty = 1]);
}

class TakeItem extends Eff {
  final String item;
  final int qty;
  const TakeItem(this.item, [this.qty = 1]);
}

class StartMission extends Eff {
  final String mission;
  const StartMission(this.mission);
}

class FailMission extends Eff {
  final String mission;
  const FailMission(this.mission);
}

class Discover extends Eff {
  final String discovery;
  const Discover(this.discovery);
}

class Recruit extends Eff {
  final String crewId;
  const Recruit(this.crewId);
}

class BlockLane extends Eff {
  final String a;
  final String b;
  const BlockLane(this.a, this.b);
}

class Reveal extends Eff {
  final String system;
  const Reveal(this.system);
}

class DamageSystem extends Eff {
  final ShipSystem system;
  const DamageSystem(this.system);
}

class RepairSystem extends Eff {
  final ShipSystem? system; // null = repair the first damaged system
  const RepairSystem([this.system]);
}

class Injure extends Eff {
  final String? crewId; // null = a random crew member
  const Injure([this.crewId]);
}

/// Clears every crew injury.
class Heal extends Eff {
  const Heal();
}

class GainXp extends Eff {
  final int amount;
  const GainXp(this.amount);
}

class Days extends Eff {
  final int delta;
  const Days(this.delta);
}

class QueueScene extends Eff {
  final String scene;
  final bool afterJump;
  const QueueScene(this.scene, {this.afterJump = false});
}

class SetChapter extends Eff {
  final int chapter;
  const SetChapter(this.chapter);
}

class EndGame extends Eff {
  final String ending;
  const EndGame(this.ending);
}

// ─── Content definitions ──────────────────────────────────────────────────────

enum Approach { tactical, diplomatic, moral, scientific, crew, command }

extension ApproachInfo on Approach {
  String get label => switch (this) {
        Approach.tactical => 'TACTICAL',
        Approach.diplomatic => 'DIPLOMATIC',
        Approach.moral => 'MORAL',
        Approach.scientific => 'SCIENTIFIC',
        Approach.crew => 'CREW',
        Approach.command => 'COMMAND',
      };
}

class Reaction {
  final int trust;
  final String line;
  const Reaction(this.trust, this.line);
}

class Outcome {
  final String text;
  final List<Eff> effects;
  final Map<String, Reaction> reactions;

  /// One sentence for the story journal; defaults to the decision record only.
  final String? journal;
  const Outcome(this.text, {this.effects = const [], this.reactions = const {}, this.journal});
}

class Check {
  final Skill skill;
  final int difficulty;
  final Outcome success;
  final Outcome failure;
  const Check(this.skill, this.difficulty, {required this.success, required this.failure});
}

class Option {
  final String id;
  final String label;
  final String hint;
  final Approach approach;
  final Cond? requires; // shown but locked when false
  final Cond? visibleIf; // hidden entirely when false
  final Outcome? outcome;
  final Check? check;
  const Option({
    required this.id,
    required this.label,
    required this.hint,
    required this.approach,
    this.requires,
    this.visibleIf,
    this.outcome,
    this.check,
  }) : assert(outcome != null || check != null);
}

enum SceneKind { story, mission, encounter, crew, discovery }

class Scene {
  final String id;
  final String title;
  final String tag;
  final SceneKind kind;
  final String? speaker; // crew id or NPC display name
  final List<String> body;
  final List<Option> options;

  /// For random events: when the scene may fire. Ignored for scripted scenes.
  final Cond? when;
  final bool randomPool;
  final int weight;
  const Scene({
    required this.id,
    required this.title,
    required this.tag,
    required this.kind,
    required this.body,
    required this.options,
    this.speaker,
    this.when,
    this.randomPool = false,
    this.weight = 10,
  });
}

enum MissionType { main, crew, rescue, science, diplomatic, engineering, exploration }

extension MissionTypeInfo on MissionType {
  String get label => switch (this) {
        MissionType.main => 'MAIN STORY',
        MissionType.crew => 'CREW',
        MissionType.rescue => 'RESCUE',
        MissionType.science => 'SCIENCE',
        MissionType.diplomatic => 'DIPLOMATIC',
        MissionType.engineering => 'ENGINEERING',
        MissionType.exploration => 'EXPLORATION',
      };
}

class Briefing {
  final String situation;
  final String objective;
  final String risks;
  final String resources;
  final List<String> crew;
  final List<String> approaches;
  const Briefing({
    required this.situation,
    required this.objective,
    this.risks = 'Unknown.',
    this.resources = 'Standard ship complement.',
    this.crew = const [],
    this.approaches = const [],
  });
}

class MissionStep {
  final String objective;
  final String hint;

  /// Systems where this step happens (used for map markers and arrival triggers).
  final List<String> at;

  /// Scene to play; the step completes when it resolves.
  final String? scene;

  /// Alternatively, the step completes when this flag is set.
  final String? flag;

  /// Queue [scene] after the next jump instead of on arrival.
  final bool afterJump;
  const MissionStep({
    required this.objective,
    required this.hint,
    this.at = const [],
    this.scene,
    this.flag,
    this.afterJump = false,
  });
}

class Mission {
  final String id;
  final String title;
  final MissionType type;
  final int chapter;
  final String giver;
  final Briefing briefing;
  final List<MissionStep> steps;
  final List<Eff> rewards;
  final String rewardText;

  /// Side missions are offered at a system once [offerWhen] holds; the player
  /// accepts them there. Main missions have no offer and start via effects.
  final String? offerAt;
  final Cond? offerWhen;
  const Mission({
    required this.id,
    required this.title,
    required this.type,
    required this.chapter,
    required this.giver,
    required this.briefing,
    required this.steps,
    this.rewards = const [],
    this.rewardText = '',
    this.offerAt,
    this.offerWhen,
  });
}

enum ItemKind { mission, artifact, equipment, consumable, key }

extension ItemKindInfo on ItemKind {
  String get label => switch (this) {
        ItemKind.mission => 'Mission Object',
        ItemKind.artifact => 'Artifact',
        ItemKind.equipment => 'Equipment',
        ItemKind.consumable => 'Consumable',
        ItemKind.key => 'Credentials',
      };
}

class Item {
  final String id;
  final String name;
  final ItemKind kind;
  final String rarity;
  final String description;
  final String use;

  /// If set, the item can be used from the inventory (consumed when [consumable]).
  final List<Eff> onUse;
  final Cond? usableIf;
  final String? useLabel;
  final int price; // 0 = not sold
  const Item({
    required this.id,
    required this.name,
    required this.kind,
    required this.description,
    required this.use,
    this.rarity = 'Standard',
    this.onUse = const [],
    this.usableIf,
    this.useLabel,
    this.price = 0,
  });
  bool get consumable => kind == ItemKind.consumable;
  bool get usable => onUse.isNotEmpty;
}

enum DiscoveryKind { planet, station, species, artifact, anomaly, civilization }

class DiscoveryDef {
  final String id;
  final String name;
  final DiscoveryKind kind;
  final String text;
  final List<Eff> rewards;
  const DiscoveryDef(this.id, this.name, this.kind, this.text, {this.rewards = const []});
}

enum SystemType { station, planet, debris, nebula, jumpgate, anomaly }

class StarSystemDef {
  final String id;
  final String name;
  final String subtitle;
  final double x;
  final double y;
  final int sector;
  final SystemType type;
  final List<String> lanes;
  final String description;
  final bool trade;
  final bool shipyard;
  final String? npc;
  final String? npcRole;
  final String? scanDiscovery;
  final List<Eff> scanEffects;
  final String? scanScene;
  final bool hidden; // not on the chart until revealed
  final List<Arrival> arrivals;
  const StarSystemDef({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.x,
    required this.y,
    required this.sector,
    required this.type,
    required this.lanes,
    required this.description,
    this.trade = false,
    this.shipyard = false,
    this.npc,
    this.npcRole,
    this.scanDiscovery,
    this.scanEffects = const [],
    this.scanScene,
    this.hidden = false,
    this.arrivals = const [],
  });
}

/// A scene that plays (once) when the ship arrives at a system and [when] holds.
class Arrival {
  final String scene;
  final Cond? when;

  /// Replay on every arrival while [when] holds (used where a refusal must not
  /// lock the player out of the story).
  final bool repeat;
  const Arrival(this.scene, [this.when, this.repeat = false]);
}

class TransitEvent {
  final String title;
  final String text;
  final bool hazard;
  final List<Eff> effects;

  /// When the player holds this, the hazard is avoided (shown in the report).
  final String? avoidedBy;
  final String? avoidedText;
  const TransitEvent(this.title, this.text, {required this.hazard, this.effects = const [], this.avoidedBy, this.avoidedText});
}

class DialogueLine {
  final String speaker;
  final String role;
  final String text;
  const DialogueLine(this.speaker, this.role, this.text);
}

class CrewDef {
  final String id;
  final String name;
  final String shortName;
  final String role;
  final CrewStatus status;
  final String pronouns;
  final String background;
  final String personality;
  final String strengths;
  final String weaknesses;
  final Map<Skill, int> skills;
  final int loyalty;
  final int fear;
  final int hope;
  final bool startsAboard;
  final Duty preferredDuty;

  /// Lines by trust tier: devoted, loyal, uneasy, resentful.
  final List<String> talk;

  /// Chapter-specific lines (index = chapter - 1). Empty string = use [talk].
  final List<String> chapterTalk;
  const CrewDef({
    required this.id,
    required this.name,
    required this.shortName,
    required this.role,
    required this.status,
    required this.pronouns,
    required this.background,
    required this.personality,
    required this.strengths,
    required this.weaknesses,
    required this.skills,
    required this.loyalty,
    required this.fear,
    required this.hope,
    required this.startsAboard,
    required this.preferredDuty,
    required this.talk,
    this.chapterTalk = const [],
  });
}

class Chapter {
  final int number;
  final String title;
  final String goal;
  final String recap;
  const Chapter(this.number, this.title, this.goal, this.recap);
}

class Ending {
  final String id;
  final String title;
  final String subtitle;
  final String body;
  const Ending(this.id, this.title, this.subtitle, this.body);
}
