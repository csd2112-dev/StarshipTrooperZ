import '../core/model.dart';
import '../core/rules.dart';

// Galaxy layout: 3 lanes x 5 sectors, plus one hidden system (The Hollow).
//
//  SECTOR     1          2            3              4            5
//  UPPER            kaveth ──── graveyard ──── kethreach ──╮
//  MID    vektara ── relay ──── wreckfield ──── vanguard ── accordprime
//  LOWER            drift ───── deadzone ─────── solune ────╯
//                                   ╲ hollow (hidden)

const kSystems = <StarSystemDef>[
  StarSystemDef(
    id: 'vektara',
    name: 'Vektara Station',
    subtitle: 'Accord orbital hub',
    x: 0.07,
    y: 0.50,
    sector: 1,
    type: SystemType.station,
    lanes: ['kaveth', 'relay', 'drift'],
    trade: true,
    shipyard: true,
    npc: 'Director Oslo',
    npcRole: 'Accord Attaché',
    description:
        'The Accord\'s inner-system hub: dry docks, propaganda screens and a million citizens who have never seen a Chithari. The Meridian was refitted here.',
    scanDiscovery: 'd_vektara',
  ),
  StarSystemDef(
    id: 'kaveth',
    name: 'New Kaveth',
    subtitle: 'Refugee world',
    x: 0.27,
    y: 0.15,
    sector: 2,
    type: SystemType.planet,
    lanes: ['vektara', 'graveyard', 'relay'],
    npc: 'Commander Tesh',
    npcRole: 'Fleet Liaison',
    description:
        'A cold, half-terraformed world crowded with evacuation camps. The Accord promised the refugees homes here. It delivered tents.',
    scanDiscovery: 'd_kaveth',
  ),
  StarSystemDef(
    id: 'relay',
    name: 'Relay Beacon Sigma',
    subtitle: 'Accord supply post',
    x: 0.27,
    y: 0.50,
    sector: 2,
    type: SystemType.station,
    lanes: ['vektara', 'kaveth', 'drift', 'wreckfield'],
    trade: true,
    shipyard: true,
    npc: 'Quartermaster Pol',
    npcRole: 'Supply Corps',
    description: 'A lonely supply post and communications relay. Half its array has been dark for a month.',
    scanDiscovery: 'd_relay',
  ),
  StarSystemDef(
    id: 'drift',
    name: 'The Drift',
    subtitle: 'Debris field',
    x: 0.27,
    y: 0.83,
    sector: 2,
    type: SystemType.debris,
    lanes: ['vektara', 'relay', 'deadzone'],
    description: 'A slow river of wreckage from a dozen battles. Scavengers live here. So do things that hunt scavengers.',
    scanDiscovery: 'd_drift',
    scanEffects: [Res(Resource.salvage, 15)],
  ),
  StarSystemDef(
    id: 'graveyard',
    name: 'The Graveyard',
    subtitle: 'Site of first contact',
    x: 0.50,
    y: 0.15,
    sector: 3,
    type: SystemType.debris,
    lanes: ['kaveth', 'wreckfield', 'kethreach'],
    description:
        'Where the war began eleven years ago. The Accord sealed this system and removed it from public charts. The wrecks were never recovered.',
    scanDiscovery: 'd_graveyard',
    scanEffects: [Res(Resource.salvage, 20)],
  ),
  StarSystemDef(
    id: 'wreckfield',
    name: 'Kaveth Wreckfield',
    subtitle: 'Salvage frontier',
    x: 0.50,
    y: 0.50,
    sector: 3,
    type: SystemType.debris,
    lanes: ['relay', 'graveyard', 'deadzone', 'kethreach', 'vanguard'],
    trade: true,
    shipyard: true,
    npc: 'Salvager Moxen',
    npcRole: 'Independent Trader',
    description: 'A contested salvage zone run by independent traders who answer to no one, least of all the Accord.',
    scanDiscovery: 'd_wreckfield',
  ),
  StarSystemDef(
    id: 'deadzone',
    name: 'The Deadzone',
    subtitle: 'Uncharted nebula',
    x: 0.50,
    y: 0.83,
    sector: 3,
    type: SystemType.nebula,
    lanes: ['drift', 'wreckfield', 'solune', 'hollow'],
    description: 'A dense ion nebula where sensors fail and ships go quiet. Some crews swear they hear singing on the comms.',
    scanDiscovery: 'd_deadzone',
    scanScene: 's_vyrathi_signal',
  ),
  StarSystemDef(
    id: 'hollow',
    name: 'The Hollow',
    subtitle: 'Vyrathi resonance chamber',
    x: 0.635,
    y: 0.665,
    sector: 3,
    type: SystemType.anomaly,
    lanes: ['deadzone'],
    hidden: true,
    description: 'A cavity in the nebula where crystal structures the size of moons hum in unison. No Accord ship has charted it.',
    scanDiscovery: 'd_hollow',
  ),
  StarSystemDef(
    id: 'kethreach',
    name: 'Keth\'ari Reach',
    subtitle: 'Keth\'ari border',
    x: 0.75,
    y: 0.15,
    sector: 4,
    type: SystemType.planet,
    lanes: ['graveyard', 'wreckfield', 'vanguard', 'accordprime'],
    npc: 'Envoy Shiral',
    npcRole: 'Keth\'ari Speaker',
    description: 'A storm-wrapped world at the edge of Keth\'ari clan space. Their warships patrol it in challenge formations.',
    scanDiscovery: 'd_kethreach',
    arrivals: [
      Arrival('s_kethari_patrol', NoFlag('ally_kethari')),
      Arrival('s_shiral', All([ChapterIn(4), NoFlag('passage_secured'), NoFlag('shiral_refused')]), true),
    ],
  ),
  StarSystemDef(
    id: 'vanguard',
    name: 'Accord Vanguard',
    subtitle: 'Forward operating base',
    x: 0.75,
    y: 0.50,
    sector: 4,
    type: SystemType.station,
    lanes: ['kethreach', 'wreckfield', 'solune', 'accordprime'],
    trade: true,
    shipyard: true,
    npc: 'Admiral Cress',
    npcRole: 'Accord Navy',
    description: 'The Accord\'s last fortress before Accord Prime. Every berth is full of warships waiting for orders.',
    scanDiscovery: 'd_vanguard',
    arrivals: [Arrival('s_cress', All([ChapterIn(4), NoFlag('passage_secured')]), true)],
  ),
  StarSystemDef(
    id: 'solune',
    name: 'Solune Expanse',
    subtitle: 'Neutral trade space',
    x: 0.75,
    y: 0.83,
    sector: 4,
    type: SystemType.planet,
    lanes: ['deadzone', 'vanguard', 'accordprime'],
    trade: true,
    npc: 'Factor Ilune',
    npcRole: 'Solune Trade Factor',
    description: 'A gas giant ringed by Solune trade platforms. Everything is for sale here, including safe passage.',
    scanDiscovery: 'd_solune',
    arrivals: [Arrival('s_solune', All([ChapterIn(4), NoFlag('passage_secured')]), true)],
  ),
  StarSystemDef(
    id: 'accordprime',
    name: 'Accord Prime',
    subtitle: 'Seat of the Civic Accord',
    x: 0.93,
    y: 0.50,
    sector: 5,
    type: SystemType.jumpgate,
    lanes: ['kethreach', 'vanguard', 'solune'],
    npc: 'High Director Vale',
    npcRole: 'Accord Command',
    description: 'Capital of the Civic Accord, behind the heaviest blockade in human space. Your destination.',
    scanDiscovery: 'd_accordprime',
  ),
];

final Map<String, StarSystemDef> kSystemById = {for (final s in kSystems) s.id: s};

/// Accord Prime is sealed until the player secures passage (Chapter 4).
const kAccordPrimeGate = HasFlag('passage_secured', 'The blockade will not let you through. Secure passage in Sector 4 first.');

// ─── Hails: short NPC lines heard on first arrival or when hailing ───────────

const kDialogue = <String, List<DialogueLine>>{
  'vektara': [
    DialogueLine('Director Oslo', 'Accord Attaché',
        'Commander. Your orders are sealed. Collect them from my office before you depart. In person.'),
  ],
  'kaveth': [
    DialogueLine('Commander Tesh', 'Fleet Liaison',
        'You made it through the inner corridor. A warning: the comms blackout in Sector 3 is not a technical fault. Something out there is listening to our signals.'),
    DialogueLine('Commander Tesh', 'Fleet Liaison',
        'Forty thousand refugees on this rock and one hospital tent. If you have medics aboard, I could use them.'),
  ],
  'relay': [
    DialogueLine('Quartermaster Pol', 'Supply Corps',
        'Sigma Relay stocks are thin, but I can move product. Credits talk out here. AccordNet requisitions take too long to matter.'),
  ],
  'wreckfield': [
    DialogueLine('Salvager Moxen', 'Independent Trader',
        'Nice ship. Shame about the war. Heading for Keth\'ari space? They don\'t shoot first, Commander. That isn\'t what the Accord tells you, but I\'ve worked this field a long time.'),
  ],
  'graveyard': [
    DialogueLine('Cpl. Maren', 'Pilot',
        'Entering the Graveyard. No beacons, no traffic. Just wrecks, and a lot of them.'),
  ],
  'deadzone': [
    DialogueLine('Zhen', 'Science Officer',
        'Sensors are degrading. Commander, there is a structured signal under the static. A system scan might isolate it.'),
  ],
  'hollow': [
    DialogueLine('Zhen', 'Science Officer',
        'They\'re not structures. They\'re listening posts. The whole Hollow is one enormous ear.'),
  ],
  'kethreach': [
    DialogueLine('Envoy Shiral', 'Keth\'ari Speaker',
        'Human ship. You fly the Accord\'s colours into clan space. Speak plainly, or do not speak.'),
  ],
  'vanguard': [
    DialogueLine('Admiral Cress', 'Accord Navy',
        'Commander. Accord Vanguard is the last friendly port before Accord Prime. Resupply if you can. The blockade will not wait for you.'),
  ],
  'solune': [
    DialogueLine('Factor Ilune', 'Solune Trade Factor',
        'Welcome, human courier. The Solune trade with all and side with none. What you buy here is yours. What you owe here is ours.'),
  ],
  'accordprime': [
    DialogueLine('Traffic Control', 'Accord Prime',
        'ACV Meridian, you are cleared for the inner berth. High Director Vale is expecting you.'),
  ],
};

// ─── Transit events: fire the first time a lane is travelled ─────────────────

const kTransitEvents = <String, List<TransitEvent>>{
  'kaveth-vektara': [
    TransitEvent('Accord Patrol Checkpoint', 'A patrol frigate flags your transponder for a standard inspection. It costs time and fuel.',
        hazard: true,
        effects: [Res(Resource.fuel, -4), Days(1)],
        avoidedBy: 'accord_clearance',
        avoidedText: 'Your Accord clearance codes wave you straight through.'),
  ],
  'relay-vektara': [
    TransitEvent('Emergency Supply Cache', 'An Accord waypoint beacon is broadcasting. The sealed cache inside is still good.',
        hazard: false, effects: [Res(Resource.rations, 10), Res(Resource.fuel, 3)]),
  ],
  'drift-vektara': [
    TransitEvent('Scattered Debris', 'The hull takes minor impacts crossing the outer belt.', hazard: true, effects: [Res(Resource.hull, -8)]),
    TransitEvent('Drifter Supply Pod', 'A pressurised container tumbles out of the field. Someone scratched the owner\'s code off the side.',
        hazard: false, effects: [Res(Resource.credits, 12), Res(Resource.rations, 5)]),
  ],
  'graveyard-kaveth': [
    TransitEvent('Chithari Scout Formation', 'Three alien scouts shadow your jump, then peel away. They know you are here.',
        hazard: true, effects: [CrewEff(fear: 5), Know(Species.chithari, 4)]),
    TransitEvent('Drive Thermal Vents', 'Residual radiation from the old war zone destabilises the jump drive.',
        hazard: true, effects: [Res(Resource.fuel, -6), Res(Resource.hull, -6)]),
  ],
  'relay-wreckfield': [
    TransitEvent('Debris Impact', 'A hull fragment from a destroyed cruiser strikes the forward plating at speed.',
        hazard: true, effects: [Res(Resource.hull, -12)]),
    TransitEvent('Abandoned Cargo Container', 'Still sealed. The manifest reads "Priority Accord Shipment: Do Not Open." You open it.',
        hazard: false, effects: [Res(Resource.credits, 18), Res(Resource.ammo, 10)]),
  ],
  'deadzone-drift': [
    TransitEvent('Ion Storm', 'The storm comes with no warning. Power stutters across every system. The sensor array burns out.',
        hazard: true, effects: [Res(Resource.hull, -12), Res(Resource.fuel, -4), DamageSystem(ShipSystem.sensors)]),
  ],
  'drift-relay': [
    TransitEvent('Ionised Fuel Pocket', 'Navigation picks up a dense ionised pocket. A quick scoop nets usable fuel.',
        hazard: false, effects: [Res(Resource.fuel, 6)]),
  ],
  'kaveth-relay': [
    TransitEvent('Refugee Convoy', 'A convoy of evacuation shuttles passes in silence. Some of the crew have family on ships like these.',
        hazard: false, effects: [CrewEff(who: Who.civilians, hope: -3, loyalty: 2)]),
  ],
  'graveyard-wreckfield': [
    TransitEvent('Dense Debris Cloud', 'Navigation at half speed through the thickest part of the old battle zone.',
        hazard: true, effects: [Res(Resource.hull, -9), Res(Resource.fuel, -3)]),
  ],
  'deadzone-wreckfield': [
    TransitEvent('Electromagnetic Anomaly', 'Sensors go dark for eleven minutes. When they come back, the crew is shaken.',
        hazard: true, effects: [CrewEff(fear: 6), Res(Resource.oxygen, -4)]),
  ],
  'deadzone-hollow': [
    TransitEvent('The Choir', 'Every speaker aboard hums one sustained note for the length of the jump. Zhen records all of it.',
        hazard: false, effects: [Know(Species.vyrathi, 10), CrewEff(fear: 4)]),
  ],
  'graveyard-kethreach': [
    TransitEvent('Wraith Squadron', 'Eight unidentified fighters hold formation on your approach, fire twice, and vanish.',
        hazard: true, effects: [Res(Resource.hull, -18), Res(Resource.ammo, -10), CrewEff(fear: 8)]),
    TransitEvent('Old War Relics', 'A derelict carrier from the first contact drifts past. Its vault has been cracked open.',
        hazard: false, effects: [Res(Resource.credits, 25), Res(Resource.salvage, 10)]),
  ],
  'kethreach-wreckfield': [
    TransitEvent('Keth\'ari Challenge Tone', 'A Keth\'ari warhorn sweeps the lane, loud enough to stress the life support lines. The crew reports headaches.',
        hazard: true, effects: [Res(Resource.oxygen, -8), CrewEff(fear: 6)]),
    TransitEvent('Abandoned Mining Station', 'Long evacuated, but the life support modules are intact.',
        hazard: false, effects: [Res(Resource.oxygen, 12), Res(Resource.medicine, 6)]),
  ],
  'vanguard-wreckfield': [
    TransitEvent('Accord Supply Levy', '"Commander, Vanguard requisitions ten rations for the forward post. It is not a request."',
        hazard: true,
        effects: [Res(Resource.rations, -10)],
        avoidedBy: 'accord_clearance',
        avoidedText: 'Your Accord clearance marks the Meridian as priority traffic. The levy officer waves you on.'),
  ],
  'deadzone-solune': [
    TransitEvent('The Void Silence', 'No signals, no ships, no debris. Nothing for eleven hours. The silence gets into the crew.',
        hazard: true, effects: [CrewEff(fear: 7, hope: -4)]),
    TransitEvent('Hull Micro-fracture', 'The pressure differential finds a hairline crack in the outer plating. The patch holds, barely.',
        hazard: true, effects: [Res(Resource.hull, -15), Res(Resource.oxygen, -6)]),
  ],
  'kethreach-vanguard': [
    TransitEvent('Border Skirmish Debris', 'Fresh wreckage from a Keth\'ari and Accord skirmish. Nobody reported it.',
        hazard: true, effects: [Res(Resource.hull, -8), Know(Species.kethAri, 5)]),
  ],
  'solune-vanguard': [
    TransitEvent('Solune Trade Beacon', 'A Solune beacon offers free navigation data as a gesture of good faith.',
        hazard: false, effects: [Res(Resource.fuel, 5), Know(Species.solune, 5)]),
  ],
};
