// Content registry plus the story material that ties the systems together:
// crew approach preferences and per-ending epilogues.

import '../core/rules.dart';
import 'scenes_main.dart';
import 'scenes_side.dart';

final Map<String, Scene> kScenes = {
  for (final s in [...kMainScenes, ...kSideScenes]) s.id: s,
};

final List<Scene> kRandomPool = [
  for (final s in kSideScenes)
    if (s.randomPool) s,
];

/// How each crew member feels about the way you handle problems. Applied as a
/// small trust shift when a decision has no explicit reaction from them, so
/// every choice nudges the crew, and their preferences can be learned.
const kApproachAffinity = <String, Map<Approach, int>>{
  // Each crew member likes two approaches and dislikes two (+2 +1 −1 −2), so
  // no style of command pleases everyone.
  'varro': {Approach.tactical: 2, Approach.command: 1, Approach.diplomatic: -1, Approach.scientific: -2},
  'yessa': {Approach.moral: 2, Approach.crew: 1, Approach.command: -1, Approach.tactical: -2},
  'drex': {Approach.crew: 2, Approach.scientific: 1, Approach.tactical: -1, Approach.command: -2},
  'maren': {Approach.command: 2, Approach.moral: 1, Approach.scientific: -1, Approach.crew: -2},
  'zhen': {Approach.scientific: 2, Approach.diplomatic: 1, Approach.command: -1, Approach.tactical: -2},
  'tomas': {Approach.crew: 2, Approach.moral: 1, Approach.tactical: -1, Approach.command: -2},
  'orvaine': {Approach.diplomatic: 2, Approach.scientific: 1, Approach.command: -1, Approach.tactical: -2},
  'cassara': {Approach.command: 2, Approach.tactical: 1, Approach.crew: -1, Approach.moral: -2},
};

/// A short phrase describing what each crew member values (shown in profiles).
const kCrewValues = <String, String>{
  'varro': 'Values decisive, tactical command. Distrusts speculation.',
  'yessa': 'Values compassion and protecting people. Dislikes violence.',
  'drex': 'Values looking after the crew. Bristles at blind obedience.',
  'maren': 'Values a clear chain of command and doing the right thing. Dislikes bending rules for favourites.',
  'zhen': 'Values curiosity and dialogue. Hates shooting first.',
  'tomas': 'Values loyalty to the crew. Distrusts officers.',
  'orvaine': 'Values negotiation and knowledge. Dislikes force.',
  'cassara': 'Values discipline and the chain of command.',
};

/// Epilogue lines: crew id → ending id → line (crew who trust you, 50+).
const kEpilogues = <String, Map<String, String>>{
  'varro': {
    'accord_hero': 'Sgt. Varro accepted a posting to Vanguard. He never spoke about the Graveyard again, even when asked.',
    'the_truth': 'Sgt. Varro testified at the first open hearing on the Tireless. He read his old squad\'s names into the record, one by one.',
    'roughneck_legend': 'Varro runs security for a free port on the frontier. Nobody there calls him Sergeant, and he seems to like it.',
  },
  'yessa': {
    'accord_hero': 'Dr. Yessa returned to New Kaveth and built a real hospital with the bonus the Accord paid you all.',
    'the_truth': 'Dr. Yessa led the first human medical team to treat Chithari wounded. She kept meticulous notes.',
    'roughneck_legend': 'Dr. Yessa keeps the Meridian\'s med bay stocked, and treats anyone who docks, no questions asked.',
  },
  'drex': {
    'accord_hero': 'Kel Drex left the Meridian at Accord Prime and opened a repair shop on Vektara. The core\'s hum still keeps him awake.',
    'the_truth': 'Kel Drex helped rebuild the relay network so the Chithari could be heard everywhere. He calls it the best job he ever had.',
    'roughneck_legend': 'Drex rebuilt the Meridian\'s drive twice on the frontier. He says the ship runs better without the Accord\'s parts.',
  },
  'maren': {
    'accord_hero': 'Cpl. Maren was promoted to flight lieutenant. She flies Vale\'s personal shuttle now, and checks her mirrors often.',
    'the_truth': 'Cpl. Maren flew the first unarmed ship into Chithari space, carrying an Accord envoy and a lot of nervous diplomats.',
    'roughneck_legend': 'Maren still flies the Meridian. She has charted eleven new lanes beyond the blockade line.',
  },
  'zhen': {
    'accord_hero': 'Zhen\'s research was classified. Zhen was reassigned to a listening post in Sector 1 and stopped answering your messages.',
    'the_truth': 'Zhen became the Accord\'s first translator of Chithari geometry. Their first published paper is dedicated to the Meridian\'s crew.',
    'roughneck_legend': 'Zhen still studies the core in the Meridian\'s lab. Every few weeks, it says something new.',
  },
  'tomas': {
    'accord_hero': 'Tomas Reyl took his share of the bonus and found his family on New Kaveth. He sends you a message every year.',
    'the_truth': 'Tomas Reyl went home to the Outer Belt, now that there is a chance of peace to rebuild it in.',
    'roughneck_legend': 'Tomas Reyl stayed. The Meridian is the only family he has left, and he says that is enough.',
  },
  'orvaine': {
    'accord_hero': 'Orvaine returned to the Solune Expanse. The Factor sent you a polite note that the debt had been noted.',
    'the_truth': 'Orvaine translated the first three-way talks between humans, Solune and Chithari. Nobody else could have done it.',
    'roughneck_legend': 'Orvaine negotiates every port fee the Meridian pays, and somehow you always come out ahead.',
  },
  'cassara': {
    'accord_hero': 'Lt. Cassara filed a glowing report on you to Admiral Cress. It was the only one in your file that wasn\'t sealed.',
    'the_truth': 'Lt. Cassara resigned her commission the day after the broadcast. She now advises the ceasefire commission.',
    'roughneck_legend': 'Lt. Cassara reported you as lost with all hands, then quietly deleted the Meridian\'s last known coordinates.',
  },
};

/// Epilogue for crew whose trust fell below 50, regardless of ending.
const kEpilogueLowTrust = <String, String>{
  'varro': 'Varro requested a transfer the day you docked. He did not say goodbye.',
  'yessa': 'Dr. Yessa left without a word. Her resignation letter was one line long.',
  'drex': 'Drex walked off the ship at the first port and never looked back.',
  'maren': 'Maren asked never to fly under your command again.',
  'zhen': 'Zhen disappeared at the first station. Their research went with them.',
  'tomas': 'Tomas Reyl left at the first port. You heard he found work on a salvage crew.',
  'orvaine': 'Orvaine returned to the Solune with a very unflattering report.',
  'cassara': 'Lt. Cassara\'s report to Admiral Cress recommended you never command again.',
};

/// Special-case lines that override the defaults when a story flag is set.
const kEpilogueFlagOverrides = <String, Map<String, String>>{
  'zhen_confined': {
    'zhen': 'Zhen never forgave the confinement. They left the Meridian at the first port, taking their notes on the core with them.',
  },
  'varro_witness': {
    'varro': 'Varro visits the Graveyard every year on the anniversary. He no longer goes alone.',
  },
};

/// Narration for the {core} placeholder in the final scene.
String coreStatusLine(int fragments) {
  if (fragments >= 3) {
    return 'Zhen\'s voice in your earpiece, very quiet: "Commander, I\'ve decoded enough of it. If you want the whole Accord to hear what the core says, I can broadcast from here."';
  }
  if (fragments > 0) {
    return 'The core pulses in its case. You have decoded only $fragments fragment${fragments == 1 ? '' : 's'} of its message, not enough to make anyone listen.';
  }
  return 'The core sits silent in its case. Whatever it is trying to say, you never learned how to hear it.';
}
