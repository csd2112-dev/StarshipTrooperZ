import '../core/model.dart';
import '../core/rules.dart';

// Side missions, crew moments and random transit events.

const kSideScenes = <Scene>[
  // ── Rescue: The Drift (legacy: distress_signal) ──────────────────────────
  Scene(
    id: 's_distress',
    title: 'DISTRESS SIGNAL',
    tag: 'THE DRIFT · CIVILIAN TRANSPORT',
    kind: SceneKind.mission,
    speaker: 'maren',
    body: [
      'Sensors lock onto a civilian transport drifting in the debris. Life signs confirm survivors, a mix of citizens and civilians. The distress signal has been looping for six hours.',
      'Maren flags it: "Commander, nobody sends a manual distress that long without checking in. Either they can\'t respond, or something is doing it for them."',
    ],
    options: [
      Option(
        id: 'board',
        label: 'Board the transport.',
        hint: 'Risk the hull in the debris field. Crew morale rises if survivors are found.',
        approach: Approach.moral,
        outcome: Outcome(
          'You dock and board. The survivors are real: twenty-three of them. A Chithari scouting probe had been mimicking their signal, waiting for a ship to come close. '
          'Varro\'s team destroys it before it can report your position. Yessa works through the night. '
          'One survivor, a salvage specialist named Tomas Reyl, asks to join your crew.',
          effects: [Res(Resource.hull, -5), CrewEff(loyalty: 6, hope: 5), StatEff(Stat.insight, 4), Res(Resource.credits, 20), Know(Species.chithari, 8), Recruit('tomas')],
          reactions: {
            'yessa': Reaction(5, 'Yessa doesn\'t sleep, and doesn\'t complain.'),
            'maren': Reaction(3, 'Maren brings the transport\'s pilot a cup of something hot.'),
          },
          journal: 'You rescued twenty-three survivors in The Drift. Tomas Reyl joined the crew.',
        ),
      ),
      Option(
        id: 'reply',
        label: 'Broadcast a reply and wait.',
        hint: 'Cautious. No risk to the ship, but you may lose them.',
        approach: Approach.tactical,
        outcome: Outcome(
          'You respond on their frequency. The signal cuts off immediately. No contact. No survivors located. '
          'Whether they got out or the probe moved on, you will never know. The crew is unsettled.',
          effects: [CrewEff(loyalty: -3, fear: 5), Know(Species.chithari, 4)],
          journal: 'You answered a distress call in The Drift. The signal went dead.',
        ),
      ),
      Option(
        id: 'leave',
        label: 'Pull back. It\'s a trap.',
        hint: 'Protect the ship. The civilians aboard will remember this.',
        approach: Approach.command,
        outcome: Outcome(
          'You order the Meridian out of the debris field. Varro says nothing. Yessa doesn\'t speak to you at dinner. The crew now knows who you are.',
          effects: [CrewEff(loyalty: -5), CrewEff(who: Who.civilians, loyalty: -6), CrewEff(fear: 3), StatEff(Stat.tension, 12), StatEff(Stat.empathy, -3), StatEff(Stat.resolve, 2), FailMission('side_distress')],
          reactions: {'yessa': Reaction(-5, 'Yessa asks to be reassigned. You refuse. She doesn\'t ask again.')},
          journal: 'You left a distress call in The Drift unanswered.',
        ),
      ),
    ],
  ),

  // ── Engineering: Relay Sigma ─────────────────────────────────────────────
  Scene(
    id: 's_relay_array',
    title: 'SIGMA\'S SILENT ARRAY',
    tag: 'RELAY BEACON SIGMA · ANTENNA SPINE',
    kind: SceneKind.mission,
    speaker: 'Quartermaster Pol',
    body: [
      'Quartermaster Pol walks you out along the relay\'s spine. Half of the antenna array is dark. "A month now. AccordNet says a repair crew is coming. AccordNet says a lot of things."',
      '"Get my array working and I\'ll pay you, and I\'ll remember it next time you need supplies."',
    ],
    options: [
      Option(
        id: 'repair',
        label: 'Send an engineer out on the spine.',
        hint: 'Straightforward repair work.',
        approach: Approach.crew,
        check: Check(
          Skill.tech,
          45,
          success: Outcome(
            'Six hours on the spine. When the array lights up, half the station cheers. Pol pays in full and marks the Meridian as a priority customer: '
            'trade prices at Relay Sigma are lower for you from now on.',
            effects: [Res(Resource.credits, 40), SetFlag('pol_friend')],
            journal: 'You repaired Relay Sigma\'s array. Quartermaster Pol now gives you better prices.',
          ),
          failure: Outcome(
            'The array sparks, flares and dies again. Pol is gracious about it, but pays only for the parts.',
            effects: [Res(Resource.credits, 10)],
            journal: 'Your attempt to repair Relay Sigma\'s array failed.',
          ),
        ),
      ),
      Option(
        id: 'analyse',
        label: 'Have the science station analyse the interference.',
        hint: 'The array may not be broken at all.',
        approach: Approach.scientific,
        check: Check(
          Skill.science,
          50,
          success: Outcome(
            'The array isn\'t broken. It is being jammed from Sector 3, on a band nobody in the Accord uses: the same band the core pulses on. '
            'Pol pays well for the report and promises you better prices.',
            effects: [Res(Resource.credits, 25), StatEff(Stat.insight, 6), Know(Species.chithari, 6), SetFlag('pol_friend')],
            journal: 'Relay Sigma is being jammed on the core\'s band from Sector 3.',
          ),
          failure: Outcome(
            'The interference is too dense to untangle. Pol thanks you for trying.',
            effects: [Res(Resource.credits, 5)],
          ),
        ),
      ),
      Option(
        id: 'decline',
        label: 'Not our problem.',
        hint: 'Keep moving.',
        approach: Approach.command,
        outcome: Outcome('Pol shrugs. "Figured." The array stays dark.', effects: [FailMission('side_relay_array')]),
      ),
    ],
  ),

  // ── Rescue / medical: New Kaveth (Yessa) ─────────────────────────────────
  Scene(
    id: 's_kaveth_fever',
    title: 'VESPER FEVER',
    tag: 'NEW KAVETH · REFUGEE CAMP 9',
    kind: SceneKind.mission,
    speaker: 'yessa',
    body: [
      'Camp 9 is a field of patched tents under a white sky. Commander Tesh walks you past the medical tent: two hundred cases of Vesper fever, one exhausted medic, no antivirals.',
      'Dr. Yessa is already rolling up her sleeves. "Give me a day and our med stores, Commander. I can stop this."',
      'Tesh lowers his voice. "Accord protocol is to quarantine the camp and move on. Nobody would blame you."',
    ],
    options: [
      Option(
        id: 'treat',
        label: 'Give Yessa the time and the supplies.',
        hint: 'Costs 20 med supplies and a day. Medical check.',
        approach: Approach.moral,
        requires: ResAtLeast(Resource.medicine, 20),
        check: Check(
          Skill.medical,
          50,
          success: Outcome(
            'Yessa and her volunteers work for thirty hours straight. The fever breaks. Tesh salutes you, something he hasn\'t done for an Accord officer in years.',
            effects: [Res(Resource.medicine, -20), Days(1), CrewEff(who: Who.civilians, loyalty: 8), StatEff(Stat.empathy, 5), StatEff(Stat.tension, -8), SetFlag('kaveth_saved')],
            reactions: {'yessa': Reaction(10, '"You let me do my job," Yessa says. "You have no idea what that means."')},
            journal: 'You stopped a Vesper fever outbreak at New Kaveth\'s Camp 9.',
          ),
          failure: Outcome(
            'You save most of them. Not all. Yessa doesn\'t sleep for two nights, and doesn\'t talk about it.',
            effects: [Res(Resource.medicine, -20), Days(1), CrewEff(crewId: 'yessa', trauma: 15), CrewEff(who: Who.civilians, loyalty: 4), StatEff(Stat.empathy, 3), SetFlag('kaveth_saved')],
            reactions: {'yessa': Reaction(4, 'Yessa thanks you for letting her try.')},
            journal: 'You fought a Vesper fever outbreak at New Kaveth and saved most of the camp.',
          ),
        ),
      ),
      Option(
        id: 'supplies',
        label: 'Leave supplies with Tesh and move on.',
        hint: 'Costs 15 med supplies. Helps a little.',
        approach: Approach.moral,
        requires: ResAtLeast(Resource.medicine, 15),
        outcome: Outcome(
          'You leave a large part of your medical stores with Tesh. It isn\'t enough, but it helps.',
          effects: [Res(Resource.medicine, -15), CrewEff(who: Who.civilians, loyalty: 3), StatEff(Stat.empathy, 2)],
          journal: 'You left medical supplies with the refugees at New Kaveth.',
        ),
      ),
      Option(
        id: 'quarantine',
        label: 'Follow protocol. Quarantine the camp.',
        hint: 'The Accord way. Yessa will not forgive it easily.',
        approach: Approach.command,
        outcome: Outcome(
          'You log the quarantine order and lift off. Yessa watches the camp shrink in the viewport and says nothing at all.',
          effects: [StatEff(Stat.reputation, 5), CrewEff(who: Who.civilians, loyalty: -6), StatEff(Stat.tension, 8)],
          reactions: {'yessa': Reaction(-8, 'Yessa stops coming to the bridge unless ordered.')},
          journal: 'You quarantined Camp 9 at New Kaveth and moved on.',
        ),
      ),
    ],
  ),

  // ── Science: The Deadzone scan (legacy: vyrathi_signal) ──────────────────
  Scene(
    id: 's_vyrathi_signal',
    title: 'RESONANCE',
    tag: 'THE DEADZONE · DEEP COMMS SCAN',
    kind: SceneKind.discovery,
    speaker: 'zhen',
    body: [
      'Your scan isolates a fragmented signal on a frequency outside standard AccordNet bands. After two hours of analysis, Zhen delivers their verdict quietly.',
      '"This is Vyrathi. I\'m certain of it. It\'s structured, not noise, and it\'s directed at us. They know our ship\'s configuration." '
          'They hesitate. "The Accord says Vyrathi contact has never been made. But this isn\'t us reaching out. They reached out first."',
    ],
    options: [
      Option(
        id: 'respond',
        label: 'Analyse and respond.',
        hint: 'Unauthorised alien contact. A lot to learn. The Accord will not approve.',
        approach: Approach.scientific,
        outcome: Outcome(
          'Zhen composes a reply in structured harmonics, mathematically neutral. You transmit. The Vyrathi answer in forty seconds: layered, dense, '
          'and, according to Zhen, unmistakably an acknowledgement of shared intelligence. Buried in the reply is a set of coordinates deeper in the nebula.',
          effects: [StatEff(Stat.reputation, -8), StatEff(Stat.insight, 8), Know(Species.vyrathi, 25), Reveal('hollow'), StartMission('side_hollow'), Discover('d_vyrathi_voice')],
          reactions: {'zhen': Reaction(6, 'Zhen plays the reply on a loop for hours.')},
          journal: 'You answered a Vyrathi signal. They replied with coordinates to a place called the Hollow.',
        ),
      ),
      Option(
        id: 'record',
        label: 'Record it and maintain silence.',
        hint: 'Cautious. Good data. No risk.',
        approach: Approach.tactical,
        outcome: Outcome(
          'You log the full signal, let Zhen archive it and hold silence. The Vyrathi do not repeat the transmission. '
          'Whether they concluded you couldn\'t hear them, or that you chose not to answer, you may never know.',
          effects: [Res(Resource.credits, 10), StatEff(Stat.insight, 3), Know(Species.vyrathi, 12)],
          journal: 'You recorded a Vyrathi signal in the Deadzone but did not answer.',
        ),
      ),
      Option(
        id: 'blackout',
        label: 'Full radio silence. Change course.',
        hint: 'No contact, no risk.',
        approach: Approach.command,
        outcome: Outcome(
          'You order a full signal blackout. Zhen complies and says nothing. Later you find one unencrypted line in their personal log: "We had a chance."',
          effects: [StatEff(Stat.resolve, -2), Know(Species.vyrathi, 5)],
          reactions: {'zhen': Reaction(-5, 'Zhen keeps their distance for a while.')},
          journal: 'You ignored a Vyrathi signal in the Deadzone.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_hollow',
    title: 'THE HOLLOW',
    tag: 'VYRATHI RESONANCE CHAMBER',
    kind: SceneKind.discovery,
    speaker: 'zhen',
    body: [
      'The Hollow is a cavity in the nebula filled with crystal lattices the size of moons, all humming the same slow chord. The core answers immediately, louder than it has ever pulsed.',
      'Zhen is breathing fast. "They\'re offering something, Commander. A key. I think they want to help us read the core. I think they\'ve been waiting for someone to carry it here."',
    ],
    options: [
      Option(
        id: 'attune',
        label: 'Let the Vyrathi tune the core.',
        hint: 'Science check. The chord may be more than the ship can take.',
        approach: Approach.scientific,
        check: Check(
          Skill.science,
          50,
          success: Outcome(
            'The chord rises until the hull itself sings. When it fades, a shard of living crystal has grown on the core\'s casing. Zhen breaks it free gently. The core is quieter now, and clearer.',
            effects: [GiveItem('vyrathi_shard'), AddCounter('core'), Know(Species.vyrathi, 20), StatEff(Stat.insight, 10)],
            reactions: {'zhen': Reaction(6, 'Zhen holds the shard as if it were a newborn.')},
            journal: 'The Vyrathi tuned the core at the Hollow and left you a resonance shard.',
          ),
          failure: Outcome(
            'The chord is too much for the Meridian. Life support stutters and the crew is shaken, but Zhen recovers a shard of the crystal before the chord fades.',
            effects: [GiveItem('vyrathi_shard'), DamageSystem(ShipSystem.lifeSupport), CrewEff(fear: 8), Know(Species.vyrathi, 10)],
            journal: 'The Vyrathi chord damaged your life support, but you recovered a resonance shard.',
          ),
        ),
      ),
      Option(
        id: 'record',
        label: 'Record the chord from a safe distance.',
        hint: 'Safe, valuable data.',
        approach: Approach.tactical,
        outcome: Outcome(
          'You record six hours of the chord. Every data broker in the sector will want a copy.',
          effects: [Know(Species.vyrathi, 12), Res(Resource.credits, 25), StatEff(Stat.insight, 4)],
          journal: 'You recorded the Vyrathi chord at the Hollow.',
        ),
      ),
      Option(
        id: 'leave',
        label: 'This isn\'t our business. Leave.',
        hint: 'Zhen will be disappointed.',
        approach: Approach.command,
        outcome: Outcome(
          'You turn the Meridian around. The chord follows you out of the nebula and then, slowly, fades.',
          effects: [Know(Species.vyrathi, 3)],
          reactions: {'zhen': Reaction(-5, '"They waited centuries," Zhen says quietly.')},
        ),
      ),
    ],
  ),

  // ── Crew: Drex ───────────────────────────────────────────────────────────
  Scene(
    id: 's_drex_reactor',
    title: 'GHOST IN THE REACTOR',
    tag: 'ENGINEERING · 0300 SHIP TIME',
    kind: SceneKind.crew,
    speaker: 'drex',
    body: [
      'Drex finds you in the mess at 0300, holding a device the size of a thumbnail. "Found this welded inside the reactor shielding. Accord tracking beacon, military grade. '
          'It\'s been reporting our position since Vektara."',
      '"It\'s also been reporting the core\'s pulse. Every heartbeat." He sets it on the table. "Your call, Commander. But I\'d really like to smash it."',
    ],
    options: [
      Option(
        id: 'smash',
        label: 'Smash it.',
        hint: 'The Accord loses track of you. They will notice.',
        approach: Approach.crew,
        outcome: Outcome(
          'Drex smashes it with real joy. The Accord will notice the silence, eventually.',
          effects: [StatEff(Stat.reputation, -10), SetFlag('beacon_removed'), CrewEff(who: Who.civilians, loyalty: 3)],
          reactions: {'drex': Reaction(10, '"That," Drex says, "felt very good."')},
          journal: 'Drex found an Accord tracking beacon in the reactor. You let him smash it.',
        ),
      ),
      Option(
        id: 'spoof',
        label: 'Rewire it to send false telemetry.',
        hint: 'Engineering check. The best of both worlds, if it works.',
        approach: Approach.tactical,
        check: Check(
          Skill.tech,
          55,
          success: Outcome(
            'Drex grins and gets to work. By morning the beacon reports a perfectly boring courier on a perfectly boring route, and the core\'s pulse has vanished from Accord logs.',
            effects: [SetFlag('beacon_spoofed'), StatEff(Stat.insight, 3)],
            reactions: {'drex': Reaction(8, 'Drex is unbearably smug for a week.')},
            journal: 'Drex rewired an Accord tracking beacon to feed Command false telemetry.',
          ),
          failure: Outcome(
            'The beacon sends one garbled burst before dying. AccordNet queries it within the hour. You have some explaining to do.',
            effects: [StatEff(Stat.reputation, -12)],
            reactions: {'drex': Reaction(4, '"Worth a try," Drex mutters.')},
            journal: 'Your attempt to spoof an Accord tracking beacon failed.',
          ),
        ),
      ),
      Option(
        id: 'keep',
        label: 'Leave it. We have nothing to hide.',
        hint: 'Stay transparent with the Accord.',
        approach: Approach.command,
        outcome: Outcome(
          'Drex puts the beacon back exactly where he found it, very slowly. "Aye, Commander." He doesn\'t say anything else.',
          effects: [StatEff(Stat.reputation, 5)],
          reactions: {'drex': Reaction(-10, 'Drex stops volunteering information.')},
          journal: 'You left an Accord tracking beacon in place.',
        ),
      ),
    ],
  ),

  // ── Crew: Varro ──────────────────────────────────────────────────────────
  Scene(
    id: 's_varro_roster',
    title: 'THE LAST ROSTER',
    tag: 'THE GRAVEYARD · ACV TIRELESS CREW DECK',
    kind: SceneKind.crew,
    speaker: 'varro',
    body: [
      'You find Varro alone on the Tireless\'s crew deck, holding a data slate. "My squad\'s roster," he says. "The Accord told us they died holding the line against a Chithari ambush."',
      '"The log says they were ordered to fire on Chithari ships that were trying to talk. Two of them refused. They were shot for it. By us." He looks at you. "What do I do with that, Commander?"',
    ],
    options: [
      Option(
        id: 'tell',
        label: 'Tell their story. When this is over, tell everyone.',
        hint: 'Give him a purpose.',
        approach: Approach.moral,
        outcome: Outcome(
          '"Yeah," Varro says after a long while. "Yeah. Somebody should." He copies the roster to his personal log and walks out a different man.',
          effects: [CrewEff(crewId: 'varro', trauma: -10), SetFlag('varro_witness'), StatEff(Stat.insight, 5)],
          reactions: {'varro': Reaction(12, 'Varro stands a little straighter.')},
          journal: 'Varro learned the truth about his squad and swore to testify.',
        ),
      ),
      Option(
        id: 'duty',
        label: 'They were soldiers. So are you. Let it rest.',
        hint: 'Keep him steady for the mission.',
        approach: Approach.command,
        outcome: Outcome(
          '"Soldiers," Varro repeats. He sets the slate down and doesn\'t pick it up again. He is quiet for days.',
          effects: [CrewEff(crewId: 'varro', trauma: 10), StatEff(Stat.authority, 3)],
          reactions: {'varro': Reaction(3, 'Varro returns to duty without a word.')},
          journal: 'You told Varro to let his squad\'s truth rest.',
        ),
      ),
      Option(
        id: 'stay',
        label: 'Stay with him for a while.',
        hint: 'Say nothing. Just be there.',
        approach: Approach.crew,
        outcome: Outcome(
          'You don\'t say much. Neither does he. You sit with him until the ship\'s night ends, and when he stands, he puts a hand on your shoulder.',
          effects: [CrewEff(crewId: 'varro', hope: 6, trauma: -15), StatEff(Stat.empathy, 4)],
          reactions: {'varro': Reaction(8, 'Varro nods to you on the bridge the next morning, the way he nods to old friends.')},
          journal: 'You sat with Varro through the night after he learned the truth about his squad.',
        ),
      ),
    ],
  ),

  // ── Crew: Zhen (legacy: the_spy) ─────────────────────────────────────────
  Scene(
    id: 's_the_spy',
    title: 'PRIVATE CONSULTATION',
    tag: 'COMMANDER\'S QUARTERS',
    kind: SceneKind.crew,
    speaker: 'zhen',
    body: [
      'Zhen requests a private meeting in your quarters. They close the door and don\'t sit down.',
      '"I\'ve been reporting to Civic Intelligence since before we departed. Everything so far has been classified routine. I\'m telling you because..." They stop, then start again. '
          '"The next time you defy an Accord order, and I\'ve read the mission parameters, you will, I won\'t be able to protect the report. '
          'You should know what I am before you decide what I am to you."',
    ],
    options: [
      Option(
        id: 'thank',
        label: 'Thank them, and reassign them to science duties only.',
        hint: 'Extend trust. The Accord will notice the change.',
        approach: Approach.moral,
        outcome: Outcome(
          'You thank them and restrict them to xenodata analysis: no command access, no comms logs. Zhen nods once and accepts it. '
          'What they choose to report after that is their decision, not yours.',
          effects: [CrewEff(who: Who.civilians, loyalty: 6), StatEff(Stat.resolve, 3), StatEff(Stat.empathy, 3), StatEff(Stat.reputation, -5), StatEff(Stat.insight, 5)],
          reactions: {'zhen': Reaction(10, 'Zhen looks lighter than you have ever seen them.')},
          journal: 'Zhen confessed to reporting on you for Civic Intelligence. You thanked them.',
        ),
      ),
      Option(
        id: 'confine',
        label: 'Confine them to quarters until arrival.',
        hint: 'Decisive. Order is kept. Civilian trust collapses.',
        approach: Approach.command,
        outcome: Outcome(
          'You confine Zhen to quarters under guard. Varro carries out the order without expression. Yessa hears through the ventilation and does not come to the morning briefing. '
          'Order is maintained. Something else has broken. Zhen will not serve at the science station.',
          effects: [CrewEff(who: Who.civilians, loyalty: -12), CrewEff(who: Who.citizens, loyalty: 4), StatEff(Stat.authority, 3), StatEff(Stat.tension, 18), SetFlag('zhen_confined')],
          reactions: {'zhen': Reaction(-15, 'Zhen goes quietly. That is somehow worse.')},
          journal: 'You confined Zhen to quarters after they confessed to spying for Civic Intelligence.',
        ),
      ),
      Option(
        id: 'asset',
        label: 'Make them your asset. They report what you want reported.',
        hint: 'Dangerous if the Accord ever finds out.',
        approach: Approach.tactical,
        outcome: Outcome(
          'You tell Zhen what you need the Accord to believe. They listen, and they agree. What that says about both of you, you\'ll think about later. '
          'For now Zhen files reports that are technically accurate and operationally misleading.',
          effects: [StatEff(Stat.insight, 8), StatEff(Stat.empathy, 2), StatEff(Stat.authority, -2), SetFlag('zhen_asset')],
          reactions: {'zhen': Reaction(5, 'Zhen gives you a long, appraising look, and smiles.')},
          journal: 'Zhen confessed to spying, and you turned them into your own asset.',
        ),
      ),
    ],
  ),

  // ── Random transit events ────────────────────────────────────────────────
  Scene(
    id: 's_rations',
    title: 'THE RATION QUESTION',
    tag: 'MESS HALL',
    kind: SceneKind.crew,
    speaker: 'yessa',
    randomPool: true,
    when: ChapterIn(1, 3),
    body: [
      'Rations are running lower than projected, and the civilians aboard have begun to organise. Dr. Yessa comes to you before it becomes a confrontation.',
      '"They\'re not making demands, not yet. Citizens are taking priority at meals. It\'s regulation, I know. But the math doesn\'t hold at this rate. '
          'Something changes soon, or they change it themselves."',
    ],
    options: [
      Option(
        id: 'equal',
        label: 'Equal rations for everyone.',
        hint: 'Breaks citizen priority. Civilians approve; citizens don\'t.',
        approach: Approach.moral,
        outcome: Outcome(
          'You cancel the citizen meal priority. The civilians eat with everyone else for the first time since departure. Yessa thanks you quietly. '
          'The Accord would not approve. That\'s probably why it felt right.',
          effects: [CrewEff(who: Who.civilians, loyalty: 10), CrewEff(who: Who.citizens, loyalty: -6), StatEff(Stat.authority, -4), StatEff(Stat.empathy, 5), StatEff(Stat.tension, -18), StatEff(Stat.reputation, -5)],
          journal: 'You ended citizen meal priority aboard the Meridian.',
        ),
      ),
      Option(
        id: 'protocol',
        label: 'Citizens first. It\'s protocol.',
        hint: 'Order is kept on paper. Resentment grows.',
        approach: Approach.command,
        outcome: Outcome(
          'Protocol stands. Citizens eat first; civilians eat what is left. Zhen stops meeting your eyes at briefings. '
          'Drex fixes a critical fuel line that afternoon and doesn\'t report it. You find out three days later.',
          effects: [CrewEff(who: Who.citizens, loyalty: 7), CrewEff(who: Who.civilians, loyalty: -10), StatEff(Stat.authority, 5), StatEff(Stat.tension, 22), StatEff(Stat.reputation, 5)],
          journal: 'You upheld citizen meal priority. Civilian resentment grew.',
        ),
      ),
      Option(
        id: 'strict',
        label: 'Strict equal rations, reduced for all.',
        hint: 'Saves food. Everyone loses something.',
        approach: Approach.tactical,
        outcome: Outcome(
          'You lock the ration system and enforce equal, reduced portions for everyone regardless of status. Nobody argues. Nobody thanks you. '
          'The numbers stabilise. The silence at meals lasts two weeks.',
          effects: [Res(Resource.rations, 10), CrewEff(loyalty: -3, fear: 6, hope: -5), StatEff(Stat.resolve, 3), StatEff(Stat.tension, -5)],
          journal: 'You imposed strict equal rations on the whole crew.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_breach',
    title: 'BREACH: PORT COMPARTMENT',
    tag: 'EMERGENCY ALERT',
    kind: SceneKind.crew,
    speaker: 'varro',
    randomPool: true,
    when: ChapterIn(1, 4),
    body: [
      'A micro-impact tears a breach in the port cargo section, right beside the civilian bunks. Hull integrity is dropping. Drex is already suited up and moving.',
      'Varro intercepts you in the corridor. "Commander, Drex is good, but he\'s not rated for emergency EVA. Let me put Maren on it." Drex overhears. He stops and turns, but says nothing.',
    ],
    options: [
      Option(
        id: 'drex',
        label: 'Let Drex handle it. He\'s already moving.',
        hint: 'Trust the civilian engineer. Citizens may resent it.',
        approach: Approach.crew,
        outcome: Outcome(
          'Drex seals the breach in forty-seven minutes and comes back in trailing exhaust residue. Varro finds something to fix on the other side of the ship. '
          'The breach is sealed. Something else just opened.',
          effects: [Res(Resource.hull, -4), CrewEff(who: Who.civilians, loyalty: 8), CrewEff(who: Who.citizens, loyalty: -4), StatEff(Stat.empathy, 3)],
          reactions: {'drex': Reaction(8, 'Drex doesn\'t thank you. He doesn\'t have to.')},
          journal: 'You trusted Drex with an emergency hull breach over Varro\'s objection.',
        ),
      ),
      Option(
        id: 'maren',
        label: 'Send Maren in, by protocol.',
        hint: 'Faster and cleaner. Drex won\'t forget it.',
        approach: Approach.command,
        outcome: Outcome(
          'Maren seals the breach in thirty-one minutes. Clean work. Drex watches from the corridor and then goes to his bunk. Yessa files a crew welfare concern that evening.',
          effects: [CrewEff(who: Who.citizens, loyalty: 5), CrewEff(who: Who.civilians, loyalty: -6), StatEff(Stat.authority, 3), StatEff(Stat.tension, 12)],
          reactions: {'drex': Reaction(-8, 'Drex starts eating alone.')},
          journal: 'You sent Maren, not Drex, to seal a hull breach.',
        ),
      ),
      Option(
        id: 'both',
        label: 'Send them both, together.',
        hint: 'Slower, with a small injury risk. Builds cooperation.',
        approach: Approach.crew,
        outcome: Outcome(
          'They work together without being told how. Drex holds the patch while Maren welds. Drex burns his hand on the seal; it is treated. '
          'They don\'t talk on the way back in, but they nod at each other, and for this crew that\'s something.',
          effects: [Res(Resource.hull, -2), Res(Resource.medicine, -3), CrewEff(loyalty: 3), StatEff(Stat.empathy, 2), StatEff(Stat.tension, -6)],
          journal: 'Drex and Maren sealed a hull breach together.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_stowaway',
    title: 'STOWAWAY',
    tag: 'CARGO BAY',
    kind: SceneKind.crew,
    speaker: 'varro',
    randomPool: true,
    when: ChapterIn(2, 4),
    body: [
      'Varro marches a girl of about twelve onto the bridge. She was hiding in the cargo bay, two crates away from the core. "Says her name is Pell. Came aboard at the last station. Says her family is on New Kaveth."',
      'The civilians in the crew are already watching to see what you do.',
    ],
    options: [
      Option(
        id: 'keep',
        label: 'She stays. Put her to work in the galley.',
        hint: 'Another mouth to feed. The civilians will approve.',
        approach: Approach.moral,
        outcome: Outcome(
          'Pell turns out to be a terrible cook and an excellent mechanic\'s assistant. Drex pretends to be annoyed by her.',
          effects: [CrewEff(who: Who.civilians, loyalty: 5), CrewEff(hope: 6), Res(Resource.rations, -6), StatEff(Stat.empathy, 3), SetFlag('pell_aboard')],
          reactions: {'yessa': Reaction(3, 'Yessa gives Pell a check-up and a lecture.')},
          journal: 'You let a stowaway named Pell stay aboard.',
        ),
      ),
      Option(
        id: 'drop',
        label: 'Drop her at the next friendly station.',
        hint: 'Safe and sensible.',
        approach: Approach.command,
        outcome: Outcome(
          'You arrange passage for Pell to New Kaveth on the next supply run. She doesn\'t say goodbye.',
          effects: [StatEff(Stat.reputation, 3), CrewEff(who: Who.civilians, loyalty: -2)],
          journal: 'You sent a stowaway named Pell home.',
        ),
      ),
      Option(
        id: 'report',
        label: 'Report her to Accord security.',
        hint: 'She was two crates from the core. Rules exist for a reason.',
        approach: Approach.command,
        outcome: Outcome(
          'Accord security takes Pell into custody at the next checkpoint. The civilians aboard stop talking when you enter a room.',
          effects: [StatEff(Stat.reputation, 6), CrewEff(who: Who.civilians, loyalty: -8), StatEff(Stat.tension, 10)],
          journal: 'You handed a twelve-year-old stowaway to Accord security.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_raiders',
    title: 'SCAVENGER AMBUSH',
    tag: 'IN TRANSIT · HOSTILE CONTACT',
    kind: SceneKind.encounter,
    speaker: 'maren',
    randomPool: true,
    when: ChapterIn(2, 4),
    body: [
      'Two scavenger gunships drop out of the debris and lock on. Their demand comes over open comms: "Cargo bay contents. All of it. Or we take it off your wreck."',
      'Maren has an escape course ready. Varro has the guns warm.',
    ],
    options: [
      Option(
        id: 'fight',
        label: 'Return fire.',
        hint: 'Combat check. Costs munitions.',
        approach: Approach.tactical,
        requires: ResAtLeast(Resource.ammo, 10),
        check: Check(
          Skill.combat,
          50,
          success: Outcome(
            'The first volley takes out one gunship\'s drive. The second runs. You salvage what\'s left.',
            effects: [Res(Resource.ammo, -10), Res(Resource.salvage, 20), CrewEff(who: Who.citizens, loyalty: 3)],
            journal: 'You fought off a scavenger ambush and salvaged the wreck.',
          ),
          failure: Outcome(
            'You drive them off, but not before they rake the hull and wound one of the gun crew.',
            effects: [Res(Resource.ammo, -10), Res(Resource.hull, -14), Injure()],
            journal: 'You drove off a scavenger ambush, at a cost.',
          ),
        ),
      ),
      Option(
        id: 'run',
        label: 'Outrun them.',
        hint: 'Engineering check: the drive must hold at full burn. Costs fuel.',
        approach: Approach.tactical,
        check: Check(
          Skill.tech,
          50,
          success: Outcome(
            'Maren takes the Meridian through a gap in the debris the gunships are too big to follow.',
            effects: [Res(Resource.fuel, -6)],
            reactions: {'maren': Reaction(3, 'Maren is grinning for an hour.')},
            journal: 'Maren outflew a scavenger ambush.',
          ),
          failure: Outcome(
            'They catch the engines with a parting shot.',
            effects: [Res(Resource.fuel, -6), DamageSystem(ShipSystem.engines)],
            journal: 'You escaped a scavenger ambush with damaged engines.',
          ),
        ),
      ),
      Option(
        id: 'pay',
        label: 'Pay them off (40 credits).',
        hint: 'Nobody gets hurt. Nobody is impressed.',
        approach: Approach.diplomatic,
        requires: ResAtLeast(Resource.credits, 40),
        outcome: Outcome(
          'They take the credits and go. Varro doesn\'t say anything, loudly.',
          effects: [Res(Resource.credits, -40), StatEff(Stat.authority, -3)],
          journal: 'You paid off a scavenger ambush.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_maren_shortcut',
    title: 'THE SHORTCUT',
    tag: 'BRIDGE · HELM',
    kind: SceneKind.crew,
    speaker: 'maren',
    randomPool: true,
    when: ChapterIn(2, 4),
    body: [
      '"Commander, there\'s an ion storm off the port bow. Standard routing takes us around it. I can take us straight through. It\'ll save a lot of fuel. Probably."',
    ],
    options: [
      Option(
        id: 'through',
        label: 'Take us through, Maren.',
        hint: 'Engineering check: shielding must hold. Saves fuel if it works.',
        approach: Approach.crew,
        check: Check(
          Skill.tech,
          50,
          success: Outcome(
            'Maren rides the storm\'s edge like a wave. You come out the far side ahead of schedule with fuel to spare.',
            effects: [Res(Resource.fuel, 8)],
            reactions: {'maren': Reaction(5, '"Told you," Maren says.')},
            journal: 'Maren flew the Meridian through an ion storm and saved fuel.',
          ),
          failure: Outcome(
            'Halfway through, lightning arcs across the hull. The sensors go dark and the hull takes a beating.',
            effects: [Res(Resource.hull, -8), Res(Resource.fuel, 2), DamageSystem(ShipSystem.sensors)],
            reactions: {'maren': Reaction(-1, 'Maren apologises three times.')},
            journal: 'An ion storm shortcut damaged the Meridian\'s sensors.',
          ),
        ),
      ),
      Option(
        id: 'around',
        label: 'Go around. We don\'t gamble with the ship.',
        hint: 'Costs a little fuel.',
        approach: Approach.command,
        outcome: Outcome('Maren sighs and plots the long way round.', effects: [Res(Resource.fuel, -3)], reactions: {'maren': Reaction(-2, 'Maren sighs.')}),
      ),
    ],
  ),

  // ── More random transit events (added for replay variety) ──────────────────
  Scene(
    id: 's_accordnet',
    title: 'ACCORDNET BULLETIN',
    tag: 'MESS HALL · INCOMING BROADCAST',
    kind: SceneKind.crew,
    speaker: 'zhen',
    randomPool: true,
    when: ChapterIn(1, 3),
    body: [
      'AccordNet runs a segment on the Meridian: "Citizen heroes carry the future through the frontier." It names Varro and Maren. It does not name anyone else aboard.',
      'Zhen turns the volume down. "Funny. I thought I was on this ship too." The mess hall goes quiet, waiting to see what you do.',
    ],
    options: [
      Option(
        id: 'correct',
        label: 'Send AccordNet a correction naming the whole crew.',
        hint: 'The civilians notice. So does Accord command.',
        approach: Approach.moral,
        outcome: Outcome(
          'You file a correction listing every name aboard. AccordNet never runs it, but a copy ends up pinned to the mess hall wall, and nobody takes it down.',
          effects: [CrewEff(who: Who.civilians, loyalty: 6), StatEff(Stat.reputation, -5), StatEff(Stat.empathy, 3)],
          journal: 'You asked AccordNet to credit the whole crew, civilians included.',
        ),
      ),
      Option(
        id: 'let_stand',
        label: 'Let it stand. Propaganda isn\'t your department.',
        hint: 'Keeps you in good standing. The civilians will remember.',
        approach: Approach.command,
        outcome: Outcome(
          'The bulletin loops for three days. Varro is quietly pleased. Zhen eats in the science lab from then on.',
          effects: [CrewEff(who: Who.citizens, loyalty: 3), CrewEff(who: Who.civilians, loyalty: -5), StatEff(Stat.reputation, 4), StatEff(Stat.tension, 6)],
          journal: 'You let an AccordNet bulletin erase the civilian crew.',
        ),
      ),
      Option(
        id: 'laugh',
        label: 'Have Drex read the next one aloud, in his anchor voice.',
        hint: 'Defuses it. Not exactly regulation.',
        approach: Approach.crew,
        outcome: Outcome(
          '"Citizen heroes," Drex intones, "bravely eating the last of the good rations." Even Varro laughs. Accord command would not.',
          effects: [CrewEff(hope: 5), StatEff(Stat.tension, -8), StatEff(Stat.authority, -2)],
          reactions: {'drex': Reaction(3, 'Drex takes a bow.')},
          journal: 'The crew turned an AccordNet bulletin into a comedy act.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_fever',
    title: 'FEVER IN THE BUNKS',
    tag: 'MED BAY · OUTBREAK',
    kind: SceneKind.crew,
    speaker: 'yessa',
    randomPool: true,
    when: All([ChapterIn(1, 4), CrewAboard('yessa', 'Dr. Yessa')]),
    body: [
      'Three crew are down with a fever that started in the civilian bunks. Dr. Yessa has it isolated, for now.',
      '"It\'s viral and it\'s fast. I can stop it if I burn through our supplies, or we ride it out and accept that some of us get very sick."',
    ],
    options: [
      Option(
        id: 'treat',
        label: 'Treat everyone, now.',
        hint: 'Medical check. Uses medicine either way.',
        approach: Approach.moral,
        check: Check(
          Skill.medical,
          45,
          success: Outcome(
            'Yessa doesn\'t sleep for two days. The fever breaks in all three patients and spreads to nobody else.',
            effects: [Res(Resource.medicine, -6), CrewEff(fear: -4, hope: 3)],
            reactions: {'yessa': Reaction(3, 'Yessa finally sleeps for eleven hours.')},
            journal: 'You spent the medical stores to stop a fever outbreak.',
          ),
          failure: Outcome(
            'The treatment slows it but does not stop it. One more crew member goes down hard before it burns out.',
            effects: [Res(Resource.medicine, -10), Injure(), CrewEff(fear: 5)],
            journal: 'A fever outbreak spread despite treatment.',
          ),
        ),
      ),
      Option(
        id: 'ride_out',
        label: 'Ration the medicine. Ride it out.',
        hint: 'Saves supplies. Someone will suffer for it.',
        approach: Approach.command,
        outcome: Outcome(
          'The fever runs its course over a week. Everyone lives. One of them will be weak for a while, and the bunks are very quiet.',
          effects: [Res(Resource.medicine, -2), Injure(), CrewEff(fear: 6, hope: -4)],
          reactions: {'yessa': Reaction(-3, 'Yessa logs every symptom, in detail, to your inbox.')},
          journal: 'You rationed medicine through a fever outbreak.',
        ),
      ),
      Option(
        id: 'kit',
        label: 'Open the trauma kit.',
        hint: 'Uses the kit instead of the general stores.',
        approach: Approach.crew,
        requires: HasItem('med_kit', 'Trauma Kit'),
        outcome: Outcome(
          'The kit\'s antivirals were meant for combat wounds. They work just as well on a fever. It is over in a day.',
          effects: [TakeItem('med_kit'), CrewEff(fear: -3, hope: 3)],
          journal: 'You used a trauma kit to end a fever outbreak.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_lifepod',
    title: 'LIFEPOD ON THE LANE',
    tag: 'IN TRANSIT · DISTRESS BEACON',
    kind: SceneKind.encounter,
    speaker: 'maren',
    randomPool: true,
    when: ChapterIn(2, 4),
    body: [
      'A single Accord lifepod tumbles across the lane, beacon still pinging. Inside is a corporal named Idris Vane, dehydrated and furious.',
      '"I deserted," she says before anyone asks. "I was at the Graveyard. I saw what we did there. Turn me in if you want. I\'m done lying about it."',
    ],
    options: [
      Option(
        id: 'take_aboard',
        label: 'Take her aboard and hear her out.',
        hint: 'Harbouring a deserter. She knows things.',
        approach: Approach.moral,
        outcome: Outcome(
          'Vane talks for two hours. The Chithari ships at the Graveyard never fired first; she was on the targeting deck. She leaves at the next port with a ration pack and a fake name.',
          effects: [Res(Resource.rations, -4), Know(Species.chithari, 6), StatEff(Stat.insight, 4), StatEff(Stat.reputation, -4)],
          journal: 'You sheltered a deserter who saw the truth of the Graveyard.',
        ),
      ),
      Option(
        id: 'turn_in',
        label: 'Hold her for Accord military police.',
        hint: 'By the book. The civilians won\'t like it.',
        approach: Approach.command,
        outcome: Outcome(
          'You transmit her name and hold her in the brig until a patrol collects her. She doesn\'t say another word. Command logs a commendation.',
          effects: [StatEff(Stat.reputation, 5), StatEff(Stat.authority, 2), CrewEff(who: Who.civilians, loyalty: -4)],
          journal: 'You handed a deserter to the Accord military police.',
        ),
      ),
      Option(
        id: 'resupply',
        label: 'Refill her pod and let her go.',
        hint: 'No questions, no record.',
        approach: Approach.diplomatic,
        outcome: Outcome(
          'Maren tops up her air and water. The pod drifts on toward Kaveth. Nobody writes it down.',
          effects: [Res(Resource.rations, -3), Res(Resource.oxygen, -3), StatEff(Stat.empathy, 2)],
          journal: 'You resupplied a deserter\'s lifepod and let her go.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_card_game',
    title: 'THE CARD GAME',
    tag: 'ENGINEERING · OFF SHIFT',
    kind: SceneKind.crew,
    speaker: 'varro',
    randomPool: true,
    when: ChapterIn(1, 4),
    body: [
      'There is a card game running behind the reactor shielding every night. Citizens and civilians, playing for ration chits. Varro wants it shut down.',
      '"It\'s gambling on duty hours, Commander. And it\'s where every rumour on this ship starts."',
    ],
    options: [
      Option(
        id: 'shut_down',
        label: 'Shut it down.',
        hint: 'Order restored. Fun confiscated.',
        approach: Approach.command,
        outcome: Outcome(
          'Varro confiscates the deck. The rumours move to the cargo bay, where you can\'t hear them.',
          effects: [StatEff(Stat.authority, 3), CrewEff(who: Who.civilians, loyalty: -3), CrewEff(hope: -3)],
          journal: 'You shut down the crew\'s card game.',
        ),
      ),
      Option(
        id: 'sit_in',
        label: 'Pull up a crate and deal yourself in.',
        hint: 'Diplomacy check. Your credits are on the table.',
        approach: Approach.crew,
        check: Check(
          Skill.diplomacy,
          45,
          success: Outcome(
            'You lose the first hand on purpose and win the next three honestly. By midnight citizens and civilians are arguing about the rules together, which is new.',
            effects: [Res(Resource.credits, 15), StatEff(Stat.tension, -10), CrewEff(loyalty: 2)],
            journal: 'You joined the crew\'s card game and won their respect.',
          ),
          failure: Outcome(
            'You are a terrible card player. The whole ship knows by breakfast. They like you a little more for it.',
            effects: [Res(Resource.credits, -15), StatEff(Stat.authority, -3), CrewEff(hope: 3), StatEff(Stat.tension, -4)],
            journal: 'You lost badly at the crew\'s card game.',
          ),
        ),
      ),
      Option(
        id: 'ignore',
        label: 'Tell Varro you didn\'t hear about it.',
        hint: 'Nothing changes.',
        approach: Approach.diplomatic,
        outcome: Outcome(
          'Varro looks at you for a long moment, then leaves. The game goes on.',
          effects: [StatEff(Stat.tension, -3)],
          reactions: {'varro': Reaction(-2, 'Varro starts doing extra patrols past engineering.')},
          journal: 'You looked the other way on the crew\'s card game.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_drive_hum',
    title: 'THE DRIVE IS SINGING',
    tag: 'ENGINEERING · HARMONIC WARNING',
    kind: SceneKind.crew,
    speaker: 'drex',
    randomPool: true,
    when: All([ChapterIn(1, 4), CrewAboard('drex', 'Drex')]),
    body: [
      'The jump drive has developed a harmonic, a high thin whine you can hear through the deck plates. Drex has his ear pressed to the housing.',
      '"It\'ll hold. Probably. I\'d rather stop for a day and do it properly. Or give me some salvage and I\'ll make it purr."',
    ],
    options: [
      Option(
        id: 'stop',
        label: 'Stop for a full day of maintenance.',
        hint: 'Costs a day and rations. Fixes anything broken.',
        approach: Approach.crew,
        outcome: Outcome(
          'Drex strips the housing, rebalances the coils, and fixes two things he wasn\'t asked to. The whine is gone.',
          effects: [Days(1), Res(Resource.rations, -5), RepairSystem(), Res(Resource.hull, 4)],
          reactions: {'drex': Reaction(3, 'Drex hums the whole time. Badly.')},
          journal: 'You stopped for a day so Drex could overhaul the drive.',
        ),
      ),
      Option(
        id: 'push_on',
        label: 'Keep flying. We can\'t lose the time.',
        hint: 'Engineering check. Failure damages the engines.',
        approach: Approach.command,
        check: Check(
          Skill.tech,
          55,
          success: Outcome(
            'The harmonic fades on its own after the next jump. Drex says that\'s worse, somehow.',
            effects: [StatEff(Stat.resolve, 2)],
            journal: 'You flew on through a drive harmonic, and it held.',
          ),
          failure: Outcome(
            'Halfway through the next burn, a coil cracks. The drive keeps working, just badly.',
            effects: [DamageSystem(ShipSystem.engines)],
            reactions: {'drex': Reaction(-3, 'Drex says nothing. He doesn\'t need to.')},
            journal: 'You ignored a drive harmonic and cracked a coil.',
          ),
        ),
      ),
      Option(
        id: 'salvage',
        label: 'Give Drex the salvage.',
        hint: 'Costs 15 salvage. A tuned drive saves fuel.',
        approach: Approach.scientific,
        requires: ResAtLeast(Resource.salvage, 15),
        outcome: Outcome(
          'Drex machines a damping ring out of wreck plating. The drive runs cooler than it has since Vektara.',
          effects: [Res(Resource.salvage, -15), Res(Resource.fuel, 6)],
          journal: 'Drex tuned the drive with salvaged parts.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_letters',
    title: 'LETTERS HOME',
    tag: 'COMMS · PERSONAL WINDOW',
    kind: SceneKind.crew,
    speaker: 'maren',
    randomPool: true,
    when: ChapterIn(2, 4),
    body: [
      'A relay comes into range long enough for personal messages. The crew have been writing for weeks. Accord regulations require every letter to pass the censor before it goes.',
      'Maren hands you the bundle. "Regulation is regulation, Commander. But you know what\'s in some of these. About the core."',
    ],
    options: [
      Option(
        id: 'censor',
        label: 'Send them through the censor.',
        hint: 'By regulation. Some letters will not arrive.',
        approach: Approach.command,
        outcome: Outcome(
          'Eleven letters go out. Four come back marked "withheld for operational security". Nobody asks which four.',
          effects: [StatEff(Stat.reputation, 3), CrewEff(loyalty: -2, hope: -3)],
          journal: 'You sent the crew\'s letters through the Accord censor.',
        ),
      ),
      Option(
        id: 'private',
        label: 'Send them on a private band, unread.',
        hint: 'The crew\'s words reach home. Command may find out.',
        approach: Approach.moral,
        outcome: Outcome(
          'Every letter goes out exactly as written. Three days later the replies start coming back, and for an evening the ship sounds like a family.',
          effects: [CrewEff(loyalty: 3, hope: 5), StatEff(Stat.tension, -5), StatEff(Stat.reputation, -5)],
          journal: 'You sent the crew\'s letters home uncensored.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_cache',
    title: 'SEALED CACHE',
    tag: 'IN TRANSIT · DEAD BUOY',
    kind: SceneKind.discovery,
    randomPool: true,
    when: ChapterIn(1, 4),
    body: [
      'A dead navigation buoy has an Accord supply cache bolted to its hull: fuel cells and ration crates under military seals. The logs say it was left for a patrol that never came back.',
    ],
    options: [
      Option(
        id: 'take_all',
        label: 'Strip it. All of it.',
        hint: 'A lot of supplies. Breaking military seals is a crime.',
        approach: Approach.tactical,
        outcome: Outcome(
          'The crew empty it in an hour. The seals go out the airlock. Somewhere, an inventory system notices.',
          effects: [Res(Resource.fuel, 10), Res(Resource.rations, 8), StatEff(Stat.reputation, -4)],
          journal: 'You broke Accord seals and stripped a supply cache.',
        ),
      ),
      Option(
        id: 'log_it',
        label: 'Take what you need and log the requisition.',
        hint: 'Less, but legal.',
        approach: Approach.command,
        outcome: Outcome(
          'You take a quarter of the cache and file the paperwork. It is the most boring thing you do all voyage, and it is all above board.',
          effects: [Res(Resource.fuel, 5), Res(Resource.rations, 4), StatEff(Stat.authority, 1)],
          journal: 'You requisitioned supplies from an Accord cache, by the book.',
        ),
      ),
      Option(
        id: 'leave',
        label: 'Leave it and broadcast its position to Kaveth refugees.',
        hint: 'You get nothing. Someone who needs it more does.',
        approach: Approach.moral,
        outcome: Outcome(
          'You put the coordinates on an open civilian band. Two days later a refugee hauler replies with a single word: thanks.',
          effects: [CrewEff(who: Who.civilians, loyalty: 4), StatEff(Stat.empathy, 3), StatEff(Stat.reputation, -2)],
          journal: 'You gave an Accord supply cache to Kaveth refugees.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_ghost_signal',
    title: 'GHOST SIGNAL',
    tag: 'CARGO BAY · THE CORE',
    kind: SceneKind.discovery,
    speaker: 'zhen',
    randomPool: true,
    when: All([ChapterIn(2, 4), CrewAboard('zhen', 'Zhen')]),
    body: [
      'At 0300 the core starts pulsing in a slow, steady rhythm. Zhen is already in the cargo bay in their sleep clothes.',
      '"It\'s answering something. Very far away, very faint. If I run the sensors hot I can triangulate it. If I\'m wrong, I cook the array."',
    ],
    options: [
      Option(
        id: 'triangulate',
        label: 'Run the sensors hot. Find it.',
        hint: 'Science check. Failure damages the sensors.',
        approach: Approach.scientific,
        check: Check(
          Skill.science,
          55,
          success: Outcome(
            'The signal comes from deep in Chithari space, on a cycle older than the war. The core is not calling for help. It is reporting in.',
            effects: [Know(Species.chithari, 8), StatEff(Stat.insight, 5)],
            reactions: {'zhen': Reaction(3, 'Zhen fills a whole notebook before breakfast.')},
            journal: 'You traced a signal the core was answering, deep in Chithari space.',
          ),
          failure: Outcome(
            'The array overloads with a crack you feel through your boots. Whatever was calling, it has gone quiet.',
            effects: [DamageSystem(ShipSystem.sensors), Know(Species.chithari, 2)],
            journal: 'You burned out the sensor array chasing a signal.',
          ),
        ),
      ),
      Option(
        id: 'shield',
        label: 'Shield the hold and log it.',
        hint: 'Safe. You will never know what it was.',
        approach: Approach.command,
        outcome: Outcome(
          'The hold gets an extra layer of plating. The pulsing stops, or at least you can no longer hear it.',
          effects: [CrewEff(fear: -3)],
          reactions: {'zhen': Reaction(-2, 'Zhen goes back to bed without a word.')},
          journal: 'You shielded the core when it began answering a signal.',
        ),
      ),
    ],
  ),
  Scene(
    id: 's_kethari_challenge',
    title: 'A CHALLENGE ISSUED',
    tag: 'IN TRANSIT · KETH\'ARI SKIFF',
    kind: SceneKind.encounter,
    speaker: 'varro',
    randomPool: true,
    when: ChapterIn(3, 4),
    body: [
      'A lone Keth\'ari skiff drops alongside and paints the Meridian with targeting light, then switches it off. Varro reads the gesture before the translator does.',
      '"It\'s a challenge, Commander. One pass each, weapons at minimum. They do it to measure a ship. Refusing isn\'t an insult, exactly. Ignoring them is."',
    ],
    options: [
      Option(
        id: 'accept',
        label: 'Accept. One pass each.',
        hint: 'Combat check. Costs munitions. They will remember you either way.',
        approach: Approach.tactical,
        requires: ResAtLeast(Resource.ammo, 6),
        check: Check(
          Skill.combat,
          50,
          success: Outcome(
            'Your pass scores the skiff\'s wingtip. Theirs misses by a hand\'s width. The pilot broadcasts your ship\'s name on every Keth\'ari band.',
            effects: [Res(Resource.ammo, -6), Know(Species.kethAri, 10), StatEff(Stat.resolve, 3)],
            journal: 'You met a Keth\'ari challenge and won the exchange.',
          ),
          failure: Outcome(
            'Their pass rakes your dorsal plating. The pilot salutes, which you are told is respectful.',
            effects: [Res(Resource.ammo, -6), Res(Resource.hull, -8), Know(Species.kethAri, 6)],
            journal: 'You lost a Keth\'ari challenge pass, honourably.',
          ),
        ),
      ),
      Option(
        id: 'decline',
        label: 'Decline formally, in their words.',
        hint: 'No risk. Knowing their customs matters here.',
        approach: Approach.diplomatic,
        outcome: Outcome(
          'You transmit the formal refusal: "We carry a burden that is not ours to risk." The skiff dips once and leaves. That, apparently, is acceptable.',
          effects: [Know(Species.kethAri, 5), StatEff(Stat.empathy, 2)],
          journal: 'You declined a Keth\'ari challenge with the proper words.',
        ),
      ),
      Option(
        id: 'ignore',
        label: 'Ignore them and keep flying.',
        hint: 'No risk. They will take it as contempt.',
        approach: Approach.command,
        outcome: Outcome(
          'The skiff shadows you to the edge of the lane, then peels away. Varro says the story will reach the Reach before you do.',
          effects: [StatEff(Stat.reputation, -2)],
          reactions: {'varro': Reaction(-2, 'Varro thinks you just made an enemy for nothing.')},
          journal: 'You ignored a Keth\'ari challenge.',
        ),
      ),
    ],
  ),
];
