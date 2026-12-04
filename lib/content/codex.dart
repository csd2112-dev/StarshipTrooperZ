import '../core/model.dart';
import '../core/rules.dart';

// ─── Items: every one has a use ──────────────────────────────────────────────

const kItemDefs = <Item>[
  Item(
    id: 'core',
    name: 'Chithari Data Core',
    kind: ItemKind.mission,
    rarity: 'Unique',
    description:
        'A sealed, faintly warm cylinder of grown crystal recovered from a dead Chithari hive-ship at Dusthold. It pulses on a band the Accord does not use.',
    use: 'Your cargo. Deliver it to Accord Prime. Each fragment of it you decode changes what you can do with it there.',
  ),
  Item(
    id: 'repair_kit',
    name: 'Repair Kit',
    kind: ItemKind.consumable,
    description: 'Sealant foam, spare couplings and a diagnostic spike.',
    use: 'Brings one damaged ship system back online and restores 10 hull.',
    onUse: [RepairSystem(), Res(Resource.hull, 10)],
    usableIf: NeedsRepair(),
    useLabel: 'REPAIR',
    price: 35,
  ),
  Item(
    id: 'med_kit',
    name: 'Trauma Kit',
    kind: ItemKind.consumable,
    description: 'Field surgery supplies and neural stabilisers.',
    use: 'Treats every injured crew member and reduces trauma across the crew.',
    onUse: [Heal(), CrewEff(trauma: -15, hope: 3)],
    usableIf: NeedsMedical(),
    useLabel: 'TREAT CREW',
    price: 30,
  ),
  Item(
    id: 'field_scanner',
    name: 'Deep-Field Scanner',
    kind: ItemKind.equipment,
    rarity: 'Advanced',
    description: 'A survey-grade sensor head bolted onto the science station.',
    use: 'Passive: +10% on science checks. System scans recover 10 extra salvage.',
    price: 45,
  ),
  Item(
    id: 'accord_clearance',
    name: 'Accord Clearance Codes',
    kind: ItemKind.key,
    rarity: 'Restricted',
    description: 'Tier-2 transit codes issued by Director Oslo.',
    use: 'Accord checkpoints and supply levies let you pass untouched. Some Accord officers will listen to you.',
  ),
  Item(
    id: 'kethari_token',
    name: 'Keth\'ari Challenge Token',
    kind: ItemKind.key,
    rarity: 'Rare',
    description: 'A notched bone disc broadcast back to you as a data-glyph. Among the Keth\'ari it means "we have seen you stand."',
    use: 'Lets you address the Keth\'ari as an equal at Keth\'ari Reach.',
  ),
  Item(
    id: 'solune_writ',
    name: 'Solune Transit Writ',
    kind: ItemKind.key,
    rarity: 'Rare',
    description: 'A neutral passage writ, recognised by every species that trades with the Solune.',
    use: 'Neutral codes that alien patrols respect, and the Accord blockade grudgingly honours.',
  ),
  Item(
    id: 'tirel_recorder',
    name: 'Tireless Flight Recorder',
    kind: ItemKind.mission,
    rarity: 'Unique',
    description: 'The black box of the ACV Tireless, the carrier that made first contact eleven years ago.',
    use: 'Proof of what happened at the Graveyard. It also unlocks a fragment of the core.',
  ),
  Item(
    id: 'vyrathi_shard',
    name: 'Vyrathi Resonance Shard',
    kind: ItemKind.artifact,
    rarity: 'Unique',
    description: 'A palm-sized crystal that hums a tone just below hearing. It sings back when the core pulses.',
    use: 'Attune it to the core in the science lab to decode one fragment.',
    onUse: [AddCounter('core'), StatEff(Stat.insight, 6), SetFlag('shard_attuned'), Know(Species.vyrathi, 10)],
    usableIf: NoFlag('shard_attuned', 'Already attuned'),
    useLabel: 'ATTUNE TO CORE',
  ),
];

final Map<String, Item> kItems = {for (final i in kItemDefs) i.id: i};

/// Items sold at every trade post. Resources are sold as bundles.
class Ware {
  final String id;
  final String name;
  final String detail;
  final int price;
  final List<Eff> effects;
  const Ware(this.id, this.name, this.detail, this.price, this.effects);
}

const kWares = <Ware>[
  Ware('fuel', 'Fuel Cell Bundle', '+25 Fuel', 30, [Res(Resource.fuel, 25)]),
  Ware('rations', 'Ration Crates', '+20 Rations', 25, [Res(Resource.rations, 20)]),
  Ware('oxygen', 'O₂ Scrubber Pack', '+25 Life Support', 30, [Res(Resource.oxygen, 25)]),
  Ware('ammo', 'Munitions Crate', '+20 Munitions', 20, [Res(Resource.ammo, 20)]),
  Ware('medicine', 'Medical Stores', '+20 Med Supplies', 25, [Res(Resource.medicine, 20)]),
  Ware('repair_kit', 'Repair Kit', 'Repairs a system, +10 Hull', 35, [GiveItem('repair_kit')]),
  Ware('med_kit', 'Trauma Kit', 'Treats injured crew', 30, [GiveItem('med_kit')]),
  Ware('field_scanner', 'Deep-Field Scanner', 'Science checks +10%, +10 salvage per scan', 45, [GiveItem('field_scanner')]),
];

// ─── Discoveries ──────────────────────────────────────────────────────────────

const kDiscoveryDefs = <DiscoveryDef>[
  DiscoveryDef('d_vektara', 'Vektara Station', DiscoveryKind.station,
      'Population 1.1 million citizens. Every public screen runs the same recruitment loop. Your scan picks up three classified docking berths that are not on any manifest.'),
  DiscoveryDef('d_kaveth', 'New Kaveth', DiscoveryKind.planet,
      'Atmosphere breathable at altitude, freezing at night. Forty thousand refugees, most of them civilians who lost their homes in the Outer Belt.'),
  DiscoveryDef('d_relay', 'Relay Beacon Sigma', DiscoveryKind.station,
      'The relay array is not broken. It is being jammed from the direction of Sector 3, on a band nobody in the Accord uses.'),
  DiscoveryDef('d_drift', 'The Drift', DiscoveryKind.anomaly,
      'Wreckage from at least nine engagements, all drifting along the same slow gravitational current. Rich salvage.',
      rewards: [Res(Resource.credits, 10)]),
  DiscoveryDef('d_graveyard', 'The Graveyard', DiscoveryKind.anomaly,
      'Three hundred and twelve hulls. Accord and Chithari wrecks lie side by side. None of the Chithari wrecks show weapon scoring from before the battle began.'),
  DiscoveryDef('d_wreckfield', 'Kaveth Wreckfield', DiscoveryKind.station,
      'An independent salvage economy of about two thousand people. They trade with everyone, including the Keth\'ari.'),
  DiscoveryDef('d_deadzone', 'The Deadzone', DiscoveryKind.anomaly,
      'An ion nebula with a structured harmonic buried in its noise. Something here is broadcasting, slowly and patiently.'),
  DiscoveryDef('d_hollow', 'The Hollow', DiscoveryKind.civilization,
      'Moon-sized crystal lattices that resonate in unison: a Vyrathi listening array. They have heard every transmission in this sector for centuries.',
      rewards: [Know(Species.vyrathi, 15), Res(Resource.credits, 30)]),
  DiscoveryDef('d_kethreach', 'Keth\'ari Reach', DiscoveryKind.civilization,
      'Clan holdfasts cut into storm cliffs. Keth\'ari warships patrol in challenge formations meant to be seen, not to ambush.',
      rewards: [Know(Species.kethAri, 10)]),
  DiscoveryDef('d_vanguard', 'Accord Vanguard', DiscoveryKind.station,
      'Forty-one warships at dock, fuelled and armed. Their orders, as far as your scan can tell, are dated after your departure.'),
  DiscoveryDef('d_solune', 'Solune Expanse', DiscoveryKind.civilization,
      'Solune trade platforms ring the gas giant. Their records go back further than the Accord\'s, and they will sell you some of them.',
      rewards: [Know(Species.solune, 10)]),
  DiscoveryDef('d_accordprime', 'Accord Prime', DiscoveryKind.planet,
      'Seat of the Civic Accord. The blockade is not facing outward. Half of its guns point at the capital.'),
  DiscoveryDef('d_chithari_mind', 'Chithari Cognition', DiscoveryKind.species,
      'Chithari drones verify their own work, revisit uncertain data and respond to geometric signals. These are the behaviours of a thinking species.'),
  DiscoveryDef('d_vyrathi_voice', 'Vyrathi Voice', DiscoveryKind.species,
      'The Vyrathi speak in layered harmonics, and they have been trying to speak to humanity for a long time.'),
  DiscoveryDef('d_tireless', 'The ACV Tireless', DiscoveryKind.artifact,
      'The first-contact carrier. Its logs show the Chithari approached transmitting the same geometric sequence again and again. The Accord fired first.'),
  DiscoveryDef('d_kethari_custom', 'The Standing', DiscoveryKind.species,
      'Keth\'ari diplomacy begins with a test of nerve. Stand unarmed and unafraid, and you are owed a hearing.'),
];

final Map<String, DiscoveryDef> kDiscoveries = {for (final d in kDiscoveryDefs) d.id: d};

// ─── Story structure ──────────────────────────────────────────────────────────

const kChapters = <Chapter>[
  Chapter(1, 'Sealed Orders', 'Collect your orders at Vektara Station and reach Relay Beacon Sigma.',
      'You took command of the ACV Meridian at Vektara Station, carrying a sealed Chithari data core bound for Accord Prime.'),
  Chapter(2, 'The Listening Dark', 'Find out what the core is answering. Follow its signal to Kaveth Wreckfield.',
      'At Relay Sigma the core woke up and began to pulse, and something deep in Sector 2 pulsed back.'),
  Chapter(3, 'The Graveyard', 'Learn what the Accord buried at the site of first contact.',
      'The Dawnhaven wreck and a cataloguing Chithari drone suggest the Chithari are not mindless. The core\'s signal points to the Graveyard, the system where the war began.'),
  Chapter(4, 'The Reach', 'Secure passage through the blockade around Accord Prime.',
      'The Graveyard\'s records show the Accord fired first eleven years ago. Accord Prime lies beyond a blockade, and you will need help to get through it.'),
  Chapter(5, 'Accord Prime', 'Reach Accord Prime and decide what the core is for.',
      'You have secured passage. High Director Vale is waiting for the core, and for your silence.'),
];

const kEndings = <String, Ending>{
  'accord_hero': Ending('accord_hero', 'ACCORD HERO', 'You delivered the core.',
      'You handed the core to High Director Vale and signed the silence order. The Civic Accord awarded you its highest commendation. '
          'The war continued on schedule. What you saw out there stays in a sealed file with your name on it.'),
  'the_truth': Ending('the_truth', 'THE TRUTH', 'You let the core speak.',
      'For eleven minutes every screen in the Accord showed what the Chithari had been trying to say since the Graveyard: a ceasefire offer, repeated for eleven years. '
          'The Accord cannot un-hear it. Neither can its citizens. Whatever comes next, it will not be the same war.'),
  'roughneck_legend': Ending('roughneck_legend', 'ROUGHNECK LEGEND', 'You chose the crew.',
      'You refused the order, kept the core and took your people out past the blockade. The Accord lists the Meridian as lost with all hands. '
          'Out on the frontier, they tell a different story about a courier who would not hand over the cargo, or the crew.'),
  'lost_ship': Ending('lost_ship', 'SHIP LOST', 'Hull integrity failed.',
      'The Meridian broke apart. The core\'s pulse was the last signal anyone detected from the wreck.'),
  'mutiny': Ending('mutiny', 'MUTINY', 'The crew took the ship.',
      'Your crew stopped trusting you, and then they stopped following you. The Meridian changed course without you on the bridge.'),
  'stranded': Ending('stranded', 'LOST IN THE DARK', 'Life support failed.',
      'Air and food ran out before the Meridian reached help. The ship drifts on, still pulsing, still carrying its cargo.'),
};

/// The opening sequence, shown once at the start of a new game.
const kIntroBeats = <String>[
  'Year 212 of the Civic Accord.\nFor eleven years humanity has been at war with the Chithari, a swarm the Accord calls mindless.',
  'Three weeks ago a salvage crew at Dusthold Outpost pulled something out of a dead Chithari hive-ship: a sealed data core.\nAccord Command wants it delivered to Accord Prime. Quietly.',
  'You are Commander {name}.\nYour ship is the ACV Meridian, a refitted courier. Your crew of five is a mix of citizens, who have served, and civilians, who were drafted for their skills. They do not always get along.',
  'Five sectors of contested space lie between Vektara Station and Accord Prime.\nThe core is in your hold. And it has started to feel warm.',
];
