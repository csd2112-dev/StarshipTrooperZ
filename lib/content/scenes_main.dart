import '../core/model.dart';
import '../core/rules.dart';

// Main-story scenes, chapter by chapter. Scenes marked "legacy" preserve the
// original encounter text with continuity fixes (names, pronouns, logic).

const kMainScenes = <Scene>[
  // ── Chapter 1: Sealed Orders ─────────────────────────────────────────────
  Scene(
    id: 's_oslo_orders',
    title: 'SEALED ORDERS',
    tag: 'VEKTARA STATION · ACCORD ATTACHÉ OFFICE',
    kind: SceneKind.story,
    speaker: 'Director Oslo',
    body: [
      'Director Oslo does not offer you a chair. The data core sits between you in a sealed case, its glass faintly fogged.',
      '"Your cargo was recovered from a Chithari hive-ship at Dusthold. You will deliver it to High Director Vale at Accord Prime, personally. '
          'You will not open it, study it, or discuss it on open channels."',
      '"Three of your crew are civilians. Civilians talk. See that they don\'t."',
    ],
    options: [
      Option(
        id: 'comply',
        label: 'Understood. It will reach Accord Prime.',
        hint: 'Earn the Director\'s trust, and his clearance codes.',
        approach: Approach.command,
        outcome: Outcome(
          '"Good." Oslo slides a data chip across the desk. "Tier-2 clearance. Accord checkpoints will let you pass. Don\'t make me regret it."',
          effects: [GiveItem('accord_clearance'), StatEff(Stat.reputation, 8), StatEff(Stat.authority, 3)],
          reactions: {
            'varro': Reaction(4, 'Varro nods once. A commander who keeps the chain of command intact.'),
            'yessa': Reaction(-2, 'Yessa, waiting in the corridor, reads your face and sighs.'),
          },
          journal: 'You accepted your sealed orders without question and received Accord clearance codes.',
        ),
      ),
      Option(
        id: 'ask',
        label: 'What exactly am I carrying?',
        hint: 'Push for answers. The Director will not like it.',
        approach: Approach.scientific,
        outcome: Outcome(
          '"A weapon, if we are lucky," Oslo says. "A warning, if we are not. Either way, it is not your concern." '
          'He doesn\'t offer you any clearance codes. He does make a note.',
          effects: [StatEff(Stat.insight, 6), StatEff(Stat.reputation, -4), SetFlag('asked_core')],
          reactions: {'zhen': Reaction(5, 'Later, Zhen quietly asks what the Director said. They look relieved that you asked.')},
          journal: 'You pressed Director Oslo about the core. He called it "a weapon, if we are lucky."',
        ),
      ),
      Option(
        id: 'crew',
        label: 'My crew deserves to know what they\'re risking.',
        hint: 'Stand up for the civilians aboard. The Accord will take note.',
        approach: Approach.moral,
        outcome: Outcome(
          '"Your crew deserves to follow orders," Oslo says coldly. But when you brief them that evening, you tell them everything you know. '
          'It isn\'t much. It is more than they expected.',
          effects: [CrewEff(who: Who.civilians, loyalty: 8), StatEff(Stat.empathy, 4), StatEff(Stat.reputation, -8), StatEff(Stat.tension, -6)],
          reactions: {
            'yessa': Reaction(6, '"Thank you," Yessa says. "Nobody ever tells us anything."'),
            'drex': Reaction(4, 'Drex grudgingly admits that you might be different.'),
            'varro': Reaction(-2, 'Varro thinks you have just made your own job harder.'),
          },
          journal: 'You briefed the whole crew on the core, against the Director\'s wishes.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_core_wakes',
    title: 'THE CORE WAKES',
    tag: 'RELAY BEACON SIGMA · CARGO BAY',
    kind: SceneKind.story,
    speaker: 'zhen',
    body: [
      'Halfway through docking at Relay Sigma, every screen on the Meridian flickers at once.',
      'Zhen calls you down to the cargo bay. The core\'s case has fogged over completely. "It\'s transmitting," they say. '
          '"A slow pulse, like a heartbeat, on a band the Accord doesn\'t use."',
      'Then the console chimes. Something deep in Sector 2 has pulsed back. At the same moment, Maren reports a distress call from The Drift.',
    ],
    options: [
      Option(
        id: 'report',
        label: 'Shield the core and report it to AccordNet.',
        hint: 'Follow orders. The Accord will approve. Zhen will not.',
        approach: Approach.command,
        outcome: Outcome(
          'Drex lines the case with shielding foil. AccordNet answers within the hour: "Acknowledged. Do not interact with the cargo." Nothing else. '
          'The answering pulse keeps coming, fainter now.',
          effects: [StatEff(Stat.reputation, 8), SetFlag('core_reported'), StartMission('side_distress')],
          reactions: {
            'varro': Reaction(3, '"By the book," Varro says. "Good."'),
            'zhen': Reaction(-5, 'Zhen says nothing, and does not look at you for the rest of the day.'),
          },
          journal: 'The core began to transmit. You shielded it and reported it to the Accord.',
        ),
      ),
      Option(
        id: 'study',
        label: 'Let Zhen record and study the pulse, quietly.',
        hint: 'Bend your orders a little to learn what the core is saying.',
        approach: Approach.scientific,
        outcome: Outcome(
          'Zhen works through the night. By morning they have something: the pulse is not noise. It is structured, compressed and repeating, '
          'like a message waiting for someone who can read it. "One fragment," Zhen says. "There are more."',
          effects: [AddCounter('core'), StatEff(Stat.insight, 8), StatEff(Stat.reputation, -3), SetFlag('core_studied'), Know(Species.chithari, 8), StartMission('side_distress')],
          reactions: {
            'zhen': Reaction(7, '"Thank you for trusting me with this," Zhen says.'),
            'varro': Reaction(-3, 'Varro reminds you, quietly, what your orders said.'),
          },
          journal: 'The core began to transmit. Zhen decoded its first fragment: it is a message.',
        ),
      ),
      Option(
        id: 'share',
        label: 'Put the pulse on the crew channel. Everyone hears it.',
        hint: 'No secrets aboard. Frightening, but it brings the crew together.',
        approach: Approach.crew,
        outcome: Outcome(
          'You pipe the pulse through every speaker on the ship. For a long minute nobody speaks. Then Maren says, "It sounds like someone knocking." '
          'The crew is frightened, but they are frightened together, and the civilians notice that you trusted them.',
          effects: [CrewEff(fear: 6), CrewEff(who: Who.civilians, loyalty: 6), StatEff(Stat.tension, -8), StatEff(Stat.insight, 4), StatEff(Stat.reputation, -5), StartMission('side_distress')],
          reactions: {
            'maren': Reaction(4, 'Maren starts calling the core "the Knocker". The name sticks.'),
            'yessa': Reaction(3, 'Yessa squeezes your arm on the way out. "Honesty. What a concept."'),
          },
          journal: 'The core began to transmit, and you let the whole crew hear it.',
        ),
      ),
    ],
  ),

  // ── Chapter 2: The Listening Dark ────────────────────────────────────────
  Scene(
    id: 's_observer',
    title: 'THE OBSERVER',
    tag: 'SECTOR 2 · CHITHARI CONTACT',
    kind: SceneKind.mission,
    speaker: 'zhen',
    body: [
      'Zhen calls you to the sensor station, voice quieter than usual. On the display, a lone Chithari drone is moving in a precise, repeating grid '
          'through the debris. It has not noticed the Meridian.',
      '"It isn\'t hunting," Zhen says slowly. "Look at the pattern. It\'s cataloguing: mineral composition, structural density. It has been running this grid for six hours." '
          'They pause. "Commander, Chithari don\'t catalogue. They don\'t study things."',
    ],
    options: [
      Option(
        id: 'destroy',
        label: 'Destroy it.',
        hint: 'By the book. No risk, no questions. Most of the crew expects this.',
        approach: Approach.tactical,
        requires: ResAtLeast(Resource.ammo, 10),
        outcome: Outcome(
          'You destroy the drone with a single precision burst. Varro gives a short nod. Zhen watches the debris scatter for a long time. '
          'Whatever it was cataloguing, it\'s gone now. That should feel like the right outcome.',
          effects: [Res(Resource.ammo, -10), CrewEff(who: Who.citizens, loyalty: 5), StatEff(Stat.insight, -8), Res(Resource.credits, 15), Know(Species.chithari, 5), QueueScene('s_the_spy', afterJump: true)],
          reactions: {
            'varro': Reaction(4, 'Varro logs the kill without comment. He approves.'),
            'zhen': Reaction(-6, 'Zhen deletes the drone\'s grid data from the main display, but not from their own files.'),
          },
          journal: 'You destroyed a Chithari drone that appeared to be studying the debris.',
        ),
      ),
      Option(
        id: 'observe',
        label: 'Observe it in complete silence.',
        hint: 'Record everything. Unsettling, but informative.',
        approach: Approach.scientific,
        outcome: Outcome(
          'You watch for four hours. The drone completes its grid, pauses, and then makes a second pass over three asteroids it has already logged. '
          'It is verifying, checking its own work. Its grid matches a sequence Zhen pulled from the core. Neither of you says what you are both thinking.',
          effects: [CrewEff(fear: 5), StatEff(Stat.insight, 15), Know(Species.chithari, 20), AddCounter('core'), Discover('d_chithari_mind'), QueueScene('s_the_spy', afterJump: true)],
          reactions: {'zhen': Reaction(5, 'Zhen transcribes every movement, hands shaking slightly.')},
          journal: 'You watched a Chithari drone verify its own work. The Chithari are not mindless.',
        ),
      ),
      Option(
        id: 'signal',
        label: 'Signal it on its own frequency.',
        hint: 'Unauthorised first contact. High risk. It changes everything if it works.',
        approach: Approach.scientific,
        check: Check(
          Skill.science,
          55,
          success: Outcome(
            'You transmit a simple geometric sequence, the kind that crosses language. The drone stops and holds position for eleven seconds. '
            'Then it leaves. Fast. Not the scatter of a startled machine: the purposeful withdrawal of something that had somewhere to be.',
            effects: [Res(Resource.fuel, -5), CrewEff(fear: 10), StatEff(Stat.reputation, -12), StatEff(Stat.insight, 22), Know(Species.chithari, 25), AddCounter('core'), Discover('d_chithari_mind'), QueueScene('s_the_spy', afterJump: true)],
            reactions: {
              'zhen': Reaction(8, 'Zhen stares at the empty display. "It answered. Commander, it answered."'),
              'varro': Reaction(-5, '"We just told the enemy exactly where we are," Varro says.'),
            },
            journal: 'You signalled a Chithari drone, and it answered with a purposeful withdrawal.',
          ),
          failure: Outcome(
            'The drone reacts to your signal as if struck. It bolts, and three minutes later a Chithari scout wing sweeps the area. Maren gets you out, but not cleanly.',
            effects: [Res(Resource.hull, -12), CrewEff(fear: 12), StatEff(Stat.insight, 10), Know(Species.chithari, 10), QueueScene('s_the_spy', afterJump: true)],
            reactions: {'varro': Reaction(-5, '"We just told the enemy exactly where we are," Varro says.')},
            journal: 'You tried to signal a Chithari drone. It fled and brought scouts.',
          ),
        ),
      ),
    ],
  ),
  Scene(
    id: 's_dawnhaven',
    title: 'RSK DAWNHAVEN',
    tag: 'KAVETH WRECKFIELD · NAVIGATION ALERT',
    kind: SceneKind.mission,
    speaker: 'zhen',
    body: [
      'The core\'s pulse leads you to the wreckage of the civilian freighter RSK Dawnhaven. No survivors. Hull scoring consistent with Chithari plasma.',
      'Zhen flags something in the debris scan and calls you over, voice careful. "Commander, the attack pattern. The Chithari didn\'t swarm this ship. '
          'They targeted life support junction nodes, in sequence. That requires understanding what a life support junction is." '
          'They don\'t finish the thought. They don\'t have to.',
    ],
    options: [
      Option(
        id: 'standard',
        label: 'Log it as a standard Chithari attack.',
        hint: 'The Accord-approved account. Something goes unexamined.',
        approach: Approach.command,
        outcome: Outcome(
          'You file it as a standard Chithari engagement. The Accord will use it in the next propaganda cycle: another reason citizens must serve. '
          'Zhen archives their own analysis separately, in a partition you choose not to inspect.',
          effects: [StatEff(Stat.reputation, 5), Know(Species.chithari, 5)],
          reactions: {'zhen': Reaction(-3, 'Zhen\'s jaw tightens, but they say nothing.')},
          journal: 'You logged the Dawnhaven as a standard Chithari attack.',
        ),
      ),
      Option(
        id: 'private',
        label: 'Flag it as anomalous in your personal log.',
        hint: 'Record the truth privately, and carry it.',
        approach: Approach.scientific,
        outcome: Outcome(
          'You enter a detailed anomaly report in your encrypted personal log: the attack geometry, the targeting sequence, the implication. '
          'Zhen adds their own analysis. Between the two of you, you now know something the Accord doesn\'t know you know.',
          effects: [StatEff(Stat.resolve, -3), StatEff(Stat.insight, 18), Know(Species.chithari, 20)],
          reactions: {'zhen': Reaction(5, 'Zhen gives you a small, grateful nod.')},
          journal: 'The Dawnhaven was targeted with precision. You recorded the truth privately.',
        ),
      ),
      Option(
        id: 'report',
        label: 'Report the anomaly to AccordNet.',
        hint: 'Report it officially and see what the Accord does with it.',
        approach: Approach.command,
        outcome: Outcome(
          'The Accord acknowledges receipt within the hour. Three days later a follow-up arrives: the anomaly has been "attributed to standard swarming behaviour '
          'with navigational coincidence." Zhen reads it over your shoulder and walks away without speaking.',
          effects: [StatEff(Stat.reputation, 5), StatEff(Stat.insight, 8), Know(Species.chithari, 12)],
          journal: 'You reported the Dawnhaven anomaly. The Accord buried it.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_moxen',
    title: 'THE GRAVEYARD COORDINATES',
    tag: 'KAVETH WRECKFIELD · SALVAGER MOXEN',
    kind: SceneKind.mission,
    speaker: 'Salvager Moxen',
    body: [
      'Moxen listens to the core\'s pulse over your comm and goes very still. "I\'ve heard that before. Eleven years ago, from the Graveyard, the night the war started."',
      '"The Accord wiped the Graveyard off every chart. I kept my own." He taps a data slate. "It\'ll cost you. Not because I\'m greedy. '
          'Because people who go there come back changed, and I like to be paid in advance."',
    ],
    options: [
      Option(
        id: 'pay',
        label: 'Pay for the coordinates (60 credits).',
        hint: 'Simple and clean.',
        approach: Approach.command,
        requires: ResAtLeast(Resource.credits, 60),
        outcome: Outcome(
          'Moxen counts the credits twice and hands over the slate. "Fly careful. The wrecks out there still have teeth."',
          effects: [Res(Resource.credits, -60), SetFlag('graveyard_coords')],
          journal: 'You bought the Graveyard coordinates from Salvager Moxen.',
        ),
      ),
      Option(
        id: 'salvage',
        label: 'Trade 25 salvage for them.',
        hint: 'Moxen deals in scrap as happily as credits.',
        approach: Approach.command,
        requires: ResAtLeast(Resource.salvage, 25),
        outcome: Outcome(
          'Moxen inspects your salvage piece by piece, grunts, and hands over the slate.',
          effects: [Res(Resource.salvage, -25), SetFlag('graveyard_coords')],
          journal: 'You traded salvage to Moxen for the Graveyard coordinates.',
        ),
      ),
      Option(
        id: 'persuade',
        label: 'Tell him what the core might be.',
        hint: 'Trust a stranger with the truth.',
        approach: Approach.diplomatic,
        check: Check(
          Skill.diplomacy,
          50,
          success: Outcome(
            'Moxen hears you out, then pushes the slate across without a word about price. "If that thing is what you think it is, the Graveyard owes it an answer."',
            effects: [SetFlag('graveyard_coords'), StatEff(Stat.insight, 3)],
            journal: 'Moxen gave you the Graveyard coordinates for free once he understood what the core might be.',
          ),
          failure: Outcome(
            '"Nice story," Moxen says. "Price just went up." You hand over 30 credits, or whatever you have.',
            effects: [Res(Resource.credits, -30), SetFlag('graveyard_coords')],
            journal: 'Moxen did not believe you, but sold you the Graveyard coordinates.',
          ),
        ),
      ),
      Option(
        id: 'threaten',
        label: 'Take the slate. You outgun him.',
        hint: 'Fast and free, but word travels in the Wreckfield.',
        approach: Approach.tactical,
        outcome: Outcome(
          'Varro\'s squad takes the slate without firing a shot. Moxen watches you go. Prices at the Wreckfield trade post will be higher from now on.',
          effects: [SetFlag('graveyard_coords'), SetFlag('moxen_hostile'), StatEff(Stat.authority, 4), CrewEff(who: Who.civilians, loyalty: -4)],
          reactions: {
            'yessa': Reaction(-4, '"We\'re supposed to be the good guys," Yessa mutters.'),
            'varro': Reaction(2, 'Varro shrugs. "Efficient."'),
          },
          journal: 'You took the Graveyard coordinates from Moxen by force.',
        ),
      ),
    ],
  ),

  // ── Chapter 3: The Graveyard ─────────────────────────────────────────────
  Scene(
    id: 's_graveyard',
    title: 'THE TIRELESS',
    tag: 'THE GRAVEYARD · FIRST CONTACT SITE',
    kind: SceneKind.story,
    speaker: 'zhen',
    body: [
      'Moxen\'s coordinates lead to a carrier hull the size of a city block, frozen mid-turn among the wrecks: the ACV Tireless, flagship of the first-contact fleet.',
      'Her flight recorder is still drawing power. So is something else. As you close to boarding range, the core in your hold begins to pulse in time with a beacon inside the Tireless.',
      'Varro has gone very quiet. He served here. Zhen is already reading the beacon. "Commander, the core and the Tireless are talking to each other."',
    ],
    options: [
      Option(
        id: 'recorder',
        label: 'Board her and recover the flight recorder.',
        hint: 'The wreck is unstable. Send someone good with structures.',
        approach: Approach.tactical,
        check: Check(
          Skill.tech,
          50,
          success: Outcome(
            'Your team cuts through three bulkheads and brings the recorder out intact. Its last entries are a slow horror: the Chithari fleet approached transmitting '
            'the same geometric sequence again and again. The fleet admiral logged it as "hostile targeting data." The Tireless fired first.',
            effects: [GiveItem('tirel_recorder'), AddCounter('core'), Discover('d_tireless'), StatEff(Stat.insight, 10), SetFlag('graveyard_truth')],
            journal: 'The Tireless recorder proves the Accord fired first at the Graveyard, eleven years ago.',
          ),
          failure: Outcome(
            'A bulkhead gives way as the team pulls the recorder free. They get out with the data, but the engineer on point is burned and the hull takes a beating from the collapse.',
            effects: [GiveItem('tirel_recorder'), AddCounter('core'), Discover('d_tireless'), Res(Resource.hull, -10), Injure(), SetFlag('graveyard_truth')],
            journal: 'You recovered the Tireless recorder at a cost. It proves the Accord fired first.',
          ),
        ),
      ),
      Option(
        id: 'link',
        label: 'Let Zhen link the core to the beacon.',
        hint: 'Let the two machines finish their conversation.',
        approach: Approach.scientific,
        check: Check(
          Skill.science,
          55,
          success: Outcome(
            'Zhen bridges the core to the Tireless beacon. For one minute every display aboard fills with geometry, the same pattern the observer drone was tracing. '
            'Zhen is crying when it ends. "It\'s a greeting," they say. "It has always been a greeting."',
            effects: [AddCounter('core', 2), StatEff(Stat.insight, 15), Discover('d_tireless'), SetFlag('graveyard_truth')],
            reactions: {'zhen': Reaction(8, 'Zhen cannot stop smiling, even through the tears.')},
            journal: 'Linked to the Tireless beacon, the core revealed itself: the Chithari were sending a greeting.',
          ),
          failure: Outcome(
            'The link floods the Meridian\'s systems with data. Sensors burn out and the core goes dark for an hour. When it wakes, it is pulsing faster.',
            effects: [DamageSystem(ShipSystem.sensors), StatEff(Stat.insight, 8), AddCounter('core'), CrewEff(fear: 8), SetFlag('graveyard_truth')],
            journal: 'Your attempt to link the core with the Tireless overloaded the sensors, but revealed a fragment of the message.',
          ),
        ),
      ),
      Option(
        id: 'scuttle',
        label: 'Scuttle the wreck, as standing Accord orders require.',
        hint: 'Bury the past. The Accord will reward it. Some of the crew won\'t forgive it.',
        approach: Approach.command,
        outcome: Outcome(
          'Varro sets the charges himself. The Tireless breaks apart in silence and the beacon dies with it. The core stops pulsing for a full day. '
          'AccordNet logs the action and adds a commendation to your file.',
          effects: [StatEff(Stat.reputation, 15), StatEff(Stat.insight, -10), SetFlag('scuttled_tireless'), CrewEff(who: Who.citizens, loyalty: 4)],
          reactions: {
            'varro': Reaction(5, '"It\'s done," Varro says. "They can rest now."'),
            'zhen': Reaction(-8, 'Zhen walks off the bridge before the wreck finishes breaking up.'),
            'yessa': Reaction(-3, 'Yessa asks how many people are still aboard those wrecks. Nobody answers.'),
          },
          journal: 'You scuttled the Tireless, the first-contact carrier, as the Accord required.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_accord_dispatch',
    title: 'TIER-1 DISPATCH',
    tag: 'IN TRANSIT · PRIORITY COMMS',
    kind: SceneKind.story,
    speaker: 'Accord Command',
    body: [
      'A priority AccordNet message arrives: Tier-1 clearance, fully encrypted. Accord Command knows you went to the Graveyard.',
      'Your new orders: divert to extract an embedded Accord propagandist from a civilian freighter, then proceed to Sector 4. '
          'The diversion costs days and fuel you cannot spare. The order is marked non-negotiable.',
      'Varro reads it over your shoulder and says nothing. Zhen looks down at their console. None of them have to say what they\'re thinking.',
    ],
    options: [
      Option(
        id: 'comply',
        label: 'Comply without comment.',
        hint: 'Accord standing improves. Crew trust drops. Expensive in fuel.',
        approach: Approach.command,
        outcome: Outcome(
          'You change course and make the extraction. The propagandist says very little and smiles a lot. Your crew watches them board, then goes back to work without speaking. '
          'The Accord logs the mission as satisfactorily completed.',
          effects: [Res(Resource.fuel, -15), Days(2), CrewEff(loyalty: -6, hope: -4), StatEff(Stat.reputation, 15), Res(Resource.credits, 30)],
          journal: 'You obeyed a Tier-1 order to divert and extract an Accord propagandist.',
        ),
      ),
      Option(
        id: 'object',
        label: 'Comply, and log a formal objection.',
        hint: 'Follow orders, but put your name on the disagreement.',
        approach: Approach.moral,
        outcome: Outcome(
          'You comply and log a formal operational objection citing fuel reserves and mission risk. The Accord acknowledges receipt. '
          'The crew sees you write it. Zhen prints a copy and keeps it.',
          effects: [Res(Resource.fuel, -15), Days(2), CrewEff(loyalty: -2), StatEff(Stat.resolve, 2), StatEff(Stat.reputation, 5), Res(Resource.credits, 30)],
          journal: 'You obeyed the diversion order, under formal protest.',
        ),
      ),
      Option(
        id: 'ignore',
        label: 'Ignore the order. Maintain heading.',
        hint: 'Accord standing drops sharply. The crew respects it. You are now on a list.',
        approach: Approach.crew,
        outcome: Outcome(
          'You do not respond to the dispatch. Maren reports a "course correction error" in the navigation log, technically accurate and diplomatically brilliant. '
          'You didn\'t ask her to do that. The Accord will follow up. That is a certainty.',
          effects: [CrewEff(loyalty: 8, hope: 6), StatEff(Stat.resolve, 5), StatEff(Stat.authority, -6), StatEff(Stat.reputation, -25), SetFlag('defied_dispatch')],
          reactions: {'maren': Reaction(5, 'Maren winks at you from the helm.')},
          journal: 'You ignored a Tier-1 Accord order. Maren covered for you in the navigation log.',
        ),
      ),
    ],
  ),

  // ── Chapter 4: The Reach ─────────────────────────────────────────────────
  Scene(
    id: 's_kethari_patrol',
    title: 'KETH\'ARI PATROL',
    tag: 'KETH\'ARI REACH · CONTESTED SPACE',
    kind: SceneKind.encounter,
    speaker: 'zhen',
    body: [
      'Three Keth\'ari warships drop out of transit directly ahead. They don\'t attack. They hold position and broadcast on an open frequency: a challenge tone, according to Zhen. Not a threat. An invitation.',
      '"They respect strength," Zhen says. "Answer with weapons drawn and it means war. Answer unarmed and they own you. '
          'There\'s a third way, but it involves Sergeant Varro, a lot of eye contact and absolute stillness."',
    ],
    options: [
      Option(
        id: 'weapons',
        label: 'Weapons hot. Hold position.',
        hint: 'Show military readiness. The Keth\'ari may take it as a challenge, and close the corridor.',
        approach: Approach.tactical,
        outcome: Outcome(
          'The Keth\'ari hold for seven minutes, then peel off in formation. Varro exhales. Zhen notes the departure vector: they are reporting your position. '
          'Within hours, Keth\'ari warships seal the Graveyard corridor.',
          effects: [CrewEff(fear: 8), CrewEff(who: Who.citizens, loyalty: 4), Know(Species.kethAri, 10), BlockLane('graveyard', 'kethreach'), SetFlag('kethari_hostile')],
          journal: 'You faced down a Keth\'ari patrol with weapons hot. They sealed the Graveyard corridor.',
        ),
      ),
      Option(
        id: 'varro',
        label: 'Send Varro forward on an unarmed channel.',
        hint: 'Keth\'ari protocol. High trust if it works. The crew will be terrified either way.',
        approach: Approach.diplomatic,
        outcome: Outcome(
          'Varro stands at the camera feed, hands visible, chin up. The Keth\'ari hold formation for three minutes, then the lead ship broadcasts a single-tone acknowledgement '
          'and a data-glyph. Zhen translates it later: roughly, "we see you." In Keth\'ari, that is a compliment.',
          effects: [CrewEff(fear: 10), CrewEff(loyalty: 4), StatEff(Stat.authority, 3), Know(Species.kethAri, 25), GiveItem('kethari_token'), Discover('d_kethari_custom')],
          reactions: {'varro': Reaction(5, 'Varro\'s hands only start shaking after the channel closes. He is proud of it anyway.')},
          journal: 'Varro stood unarmed before a Keth\'ari patrol and earned their challenge token.',
        ),
      ),
      Option(
        id: 'solune',
        label: 'Transmit Solune diplomatic codes.',
        hint: 'Invoke third-party neutrality.',
        approach: Approach.diplomatic,
        requires: AnyOf([HasItem('solune_writ', 'Solune Transit Writ'), KnowAtLeast(Species.solune, 20)], 'Requires a Solune writ or Solune knowledge 20+'),
        outcome: Outcome(
          'The Keth\'ari pause, apparently confused. After a long silence they withdraw. Using Solune codes in Keth\'ari space is technically an insult: it implies they need a mediator. '
          'Zhen thinks it only worked because it was so unexpected.',
          effects: [Know(Species.kethAri, 15), Know(Species.solune, 8), StatEff(Stat.insight, 3)],
          journal: 'You used Solune neutrality codes to send a Keth\'ari patrol on its way.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_shiral',
    title: 'THE SPEAKER OF THE REACH',
    tag: 'KETH\'ARI REACH · CLAN WARSHIP',
    kind: SceneKind.story,
    speaker: 'Envoy Shiral',
    body: [
      'Envoy Shiral receives you standing on the deck of a Keth\'ari warship, as is their custom. Their crest is scarred. Their voice is not unkind.',
      '"You carry a Chithari voice in your hold. We felt it when you crossed the border. Tell me, human: do you know what it says?"',
      '"Ask your Accord why the Solune migration ended. Ask what was found at the Graveyard. Then ask why you are carrying the answer to the one person who wants it silenced."',
    ],
    options: [
      Option(
        id: 'token',
        label: 'Show the challenge token and ask for an escort.',
        hint: 'You have stood before the Keth\'ari once already.',
        approach: Approach.diplomatic,
        requires: HasItem('kethari_token', 'Keth\'ari Challenge Token'),
        outcome: Outcome(
          'Shiral touches the glyph and laughs, a sound like falling rocks. "You stood once. Stand again with us." A clan warband will fly your flank to Accord Prime.',
          effects: [SetFlag('passage_secured'), SetFlag('ally_kethari'), Know(Species.kethAri, 15)],
          journal: 'Envoy Shiral honoured your challenge token. A Keth\'ari warband will escort you to Accord Prime.',
        ),
      ),
      Option(
        id: 'truth',
        label: 'Tell Shiral everything you know about the core.',
        hint: 'Honesty is a weapon here, if they believe you.',
        approach: Approach.diplomatic,
        check: Check(
          Skill.diplomacy,
          55,
          success: Outcome(
            'Shiral listens without moving. "Then you are a messenger, not a soldier. We honour messengers." They tell you how the Solune migration ended: '
            'the Accord drove the Solune out of human space when they tried to broker peace with the Chithari. Then Shiral grants you an escort.',
            effects: [SetFlag('passage_secured'), SetFlag('ally_kethari'), AddCounter('core'), StatEff(Stat.insight, 8), Know(Species.kethAri, 15)],
            journal: 'Shiral told you the Accord drove out the Solune for brokering peace, and granted you a Keth\'ari escort.',
          ),
          failure: Outcome(
            '"Words," Shiral says. "Every human has words." They will not escort you, but they will not stop you either. You will have to find passage elsewhere, or try again.',
            effects: [Know(Species.kethAri, 5)],
            journal: 'Shiral was not convinced by your account of the core.',
          ),
        ),
      ),
      Option(
        id: 'force',
        label: 'Demand passage. The Accord has more warships.',
        hint: 'Intimidation. The Keth\'ari despise it.',
        approach: Approach.tactical,
        outcome: Outcome(
          'Shiral regards you for a long moment. "Then go to your warships." The audience is over, and the Reach\'s route to Accord Prime is closed to you.',
          effects: [StatEff(Stat.authority, 3), StatEff(Stat.reputation, 5), BlockLane('accordprime', 'kethreach'), SetFlag('shiral_refused')],
          journal: 'You threatened Envoy Shiral. The Keth\'ari closed their route to Accord Prime.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_cress',
    title: 'THE ADMIRAL\'S OFFER',
    tag: 'ACCORD VANGUARD · WAR ROOM',
    kind: SceneKind.story,
    speaker: 'Admiral Cress',
    body: [
      'Admiral Cress meets you in a war room crowded with red markers. "The Chithari are massing at the edge of the Accord Prime approach. My fleet goes in within the week."',
      '"I can put the Meridian inside my escort screen. In return, Lieutenant Cassara joins your crew as my liaison, and the core\'s telemetry is copied to my fleet. '
          'If it is a weapon, I want to know before Vale does."',
    ],
    options: [
      Option(
        id: 'accept',
        label: 'Accept the escort, and Lieutenant Cassara.',
        hint: 'A guaranteed way through. The Admiral will be watching.',
        approach: Approach.command,
        outcome: Outcome(
          'Cress shakes your hand once. Cassara reports aboard within the hour, kit bag over one shoulder, already reading your weapons logs.',
          effects: [SetFlag('passage_secured'), SetFlag('ally_accord'), Recruit('cassara'), StatEff(Stat.reputation, 10)],
          reactions: {
            'zhen': Reaction(-4, 'Zhen quietly locks the core telemetry behind a second password.'),
            'varro': Reaction(3, 'Varro looks relieved to have another professional aboard.'),
          },
          journal: 'You accepted Admiral Cress\'s escort. Lieutenant Cassara joined the crew as liaison.',
        ),
      ),
      Option(
        id: 'clearance',
        label: 'Present Oslo\'s clearance and request passage without conditions.',
        hint: 'Your Accord credentials may carry weight here.',
        approach: Approach.command,
        requires: HasItem('accord_clearance', 'Accord Clearance Codes'),
        outcome: Outcome(
          'Cress reads Oslo\'s codes and frowns. "Oslo vouches for you. Fine. You fly in my screen, no strings attached. Don\'t make me regret it."',
          effects: [SetFlag('passage_secured'), SetFlag('ally_accord'), StatEff(Stat.reputation, 5)],
          journal: 'Oslo\'s clearance codes bought you Admiral Cress\'s escort with no strings attached.',
        ),
      ),
      Option(
        id: 'refuse',
        label: 'Decline. The core is not for sharing.',
        hint: 'Keep your independence. Find another way through.',
        approach: Approach.moral,
        outcome: Outcome(
          '"Your funeral," Cress says. You will have to find another way through the blockade. The offer stands if you change your mind.',
          effects: [StatEff(Stat.reputation, -5), StatEff(Stat.insight, 3)],
          journal: 'You declined Admiral Cress\'s offer of an escort.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_solune',
    title: 'THE PRICE OF PASSAGE',
    tag: 'SOLUNE EXPANSE · TRADE PLATFORM',
    kind: SceneKind.story,
    speaker: 'Factor Ilune',
    body: [
      'Factor Ilune is a tall, shimmering shape behind a translucent trade screen. Beside it stands a human woman in Solune silks, translating.',
      '"Passage through the blockade," the translator says. "The Solune can provide neutral transit codes. The Accord honours them, grudgingly. '
          'The price is eighty credits, or something of equal interest to the Factor."',
      'The translator adds, in her own voice: "I\'m Orvaine. If you\'re going where I think you\'re going, I\'d like to come."',
    ],
    options: [
      Option(
        id: 'buy',
        label: 'Pay eighty credits for the writ.',
        hint: 'Neutral codes, and Orvaine joins you.',
        approach: Approach.command,
        requires: ResAtLeast(Resource.credits, 80),
        outcome: Outcome(
          'The Factor\'s shimmer settles into something like satisfaction. The writ is yours, and Orvaine picks up a single bag and follows you to the airlock.',
          effects: [Res(Resource.credits, -80), GiveItem('solune_writ'), SetFlag('passage_secured'), SetFlag('ally_solune'), Recruit('orvaine')],
          journal: 'You bought a Solune transit writ. The translator Orvaine joined your crew.',
        ),
      ),
      Option(
        id: 'data',
        label: 'Offer the Factor a copy of your xenodata.',
        hint: 'The Solune value information above credits.',
        approach: Approach.scientific,
        requires: AnyOf([
          HasItem('tirel_recorder', 'Tireless Flight Recorder'),
          HasItem('vyrathi_shard', 'Vyrathi Resonance Shard'),
          KnowAtLeast(Species.chithari, 40),
        ], 'Requires recovered xenodata: the Tireless recorder, a Vyrathi shard or Chithari knowledge 40+'),
        outcome: Outcome(
          'The Factor\'s shimmer brightens. A data trade is a fine trade. The writ is yours, and Orvaine joins you with an approving look.',
          effects: [GiveItem('solune_writ'), SetFlag('passage_secured'), SetFlag('ally_solune'), Recruit('orvaine'), StatEff(Stat.reputation, -5), Know(Species.solune, 15)],
          journal: 'You traded xenodata to the Solune for a transit writ. Orvaine joined your crew.',
        ),
      ),
      Option(
        id: 'haggle',
        label: 'Negotiate the price down.',
        hint: 'The Solune respect a good bargainer.',
        approach: Approach.diplomatic,
        requires: ResAtLeast(Resource.credits, 40),
        check: Check(
          Skill.diplomacy,
          60,
          success: Outcome(
            'Orvaine translates your offer with a perfectly straight face. The Factor accepts forty credits and your gratitude, and Orvaine joins you, grinning.',
            effects: [Res(Resource.credits, -40), GiveItem('solune_writ'), SetFlag('passage_secured'), SetFlag('ally_solune'), Recruit('orvaine')],
            journal: 'You haggled the Solune down to forty credits for a transit writ. Orvaine joined your crew.',
          ),
          failure: Outcome(
            'The Factor is not insulted, only uninterested. The price stands. You can return when you are ready to pay it.',
            journal: 'The Solune Factor would not lower the price of passage.',
          ),
        ),
      ),
      Option(
        id: 'leave',
        label: 'Leave. The price is too high.',
        hint: 'You can come back later.',
        approach: Approach.command,
        outcome: Outcome('You leave the platform. Orvaine watches you go.'),
      ),
    ],
  ),

  // ── Chapter 5: Accord Prime ──────────────────────────────────────────────
  Scene(
    id: 's_final_approach',
    title: 'THE BLOCKADE',
    tag: 'ACCORD PRIME · APPROACH CORRIDOR',
    kind: SceneKind.story,
    speaker: 'maren',
    body: [
      'Accord Prime fills the viewscreen, ringed by the heaviest blockade in human space. Half its guns point outward at a Chithari swarm gathering at the system\'s edge. Half point inward.',
      'The swarm is not attacking. It is waiting. As the Meridian enters the approach corridor, the core begins to pulse so hard the deck plates hum.',
    ],
    options: [
      Option(
        id: 'kethari',
        label: 'Signal the Keth\'ari warband to take the flank.',
        hint: 'Your allies draw the blockade\'s attention.',
        approach: Approach.tactical,
        visibleIf: HasFlag('ally_kethari'),
        outcome: Outcome(
          'The warband peels away from the Meridian\'s flank in perfect formation, drawing every targeting lock on the outer ring. You slip through the inner cordon untouched.',
          effects: [Know(Species.kethAri, 5), SetFlag('arrived_clean')],
          journal: 'The Keth\'ari warband drew the blockade\'s fire and you reached Accord Prime untouched.',
        ),
      ),
      Option(
        id: 'accord',
        label: 'Fly inside Admiral Cress\'s escort screen.',
        hint: 'Nobody fires on an admiral\'s screen.',
        approach: Approach.command,
        visibleIf: HasFlag('ally_accord'),
        outcome: Outcome(
          'Cress\'s frigates close around you like a fist. You reach the inner berth while Cassara reads off threat vectors that never materialise.',
          effects: [SetFlag('arrived_clean'), StatEff(Stat.reputation, 5)],
          journal: 'You reached Accord Prime inside Admiral Cress\'s escort screen.',
        ),
      ),
      Option(
        id: 'solune',
        label: 'Transmit the Solune transit writ.',
        hint: 'Neutral codes. The pickets must honour them.',
        approach: Approach.diplomatic,
        visibleIf: HasFlag('ally_solune'),
        outcome: Outcome(
          'The blockade\'s automated pickets read the writ and part with visible reluctance. Traffic control demands your manifest three times. Maren stalls them three times.',
          effects: [SetFlag('arrived_clean')],
          journal: 'The Solune writ carried you through the blockade.',
        ),
      ),
      Option(
        id: 'run',
        label: 'Run the corridor on your own.',
        hint: 'Full burn: the drive has to hold while Maren flies. The Meridian may take fire.',
        approach: Approach.tactical,
        check: Check(
          Skill.tech,
          55,
          success: Outcome(
            'Maren threads the corridor at full burn while Drex holds the reactor just short of meltdown. Two near misses. No hits.',
            effects: [Res(Resource.fuel, -10)],
            journal: 'You ran the Accord Prime blockade at full burn and made it through unscathed.',
          ),
          failure: Outcome(
            'A picket\'s warning shot clips the drive section. You make the berth trailing coolant.',
            effects: [Res(Resource.hull, -15), DamageSystem(ShipSystem.engines), CrewEff(fear: 10)],
            journal: 'You ran the blockade and took fire on the way in.',
          ),
        ),
      ),
    ],
  ),
  Scene(
    id: 's_vale',
    title: 'THE HIGH DIRECTOR',
    tag: 'ACCORD PRIME · SEAT OF THE ACCORD',
    kind: SceneKind.story,
    speaker: 'High Director Vale',
    body: [
      'High Director Vale receives you alone, in a chamber with no windows. She does not look at the core. She looks at you.',
      '"You have read things you were not meant to read," she says. "That is forgivable. Repeating them is not. Hand me the core and sign the silence order, '
          'and you will be a hero of the Accord. The war needs heroes."',
      '{core}',
    ],
    options: [
      Option(
        id: 'deliver',
        label: 'Hand over the core. Sign the silence order.',
        hint: 'Complete your mission exactly as ordered.',
        approach: Approach.command,
        outcome: Outcome(
          'Vale takes the core without ceremony. The silence order is three pages long. You sign every one of them.',
          effects: [StatEff(Stat.reputation, 20), EndGame('accord_hero')],
          journal: 'You delivered the core to High Director Vale and signed the silence order.',
        ),
      ),
      Option(
        id: 'broadcast',
        label: 'Broadcast the core\'s message on every AccordNet band.',
        hint: 'Let everyone hear what the Chithari have been saying.',
        approach: Approach.moral,
        requires: CounterAtLeast('core', 3, '3 decoded core fragments'),
        outcome: Outcome(
          'You give Zhen the word. Vale understands a second too late. Every screen in the Accord goes white, and then the message begins.',
          effects: [EndGame('the_truth')],
          journal: 'You broadcast the core\'s message to the entire Accord.',
        ),
      ),
      Option(
        id: 'refuse',
        label: 'Refuse. Keep the core and take the crew out.',
        hint: 'Only possible if your crew will follow you anywhere.',
        approach: Approach.crew,
        requires: LoyaltyAtLeast(50),
        outcome: Outcome(
          '"No," you say. Vale is still calling for security when the Meridian\'s airlock seals behind you.',
          effects: [EndGame('roughneck_legend')],
          journal: 'You refused High Director Vale and left Accord Prime with the core and your crew.',
        ),
      ),
    ],
  ),
];
