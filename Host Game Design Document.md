# Host: Game Design Document

Dec 19, 2026 · @Raz

## Premise and pillars

Host is a GTA-style open-world game in which the car you steal is a person. You play a bioengineered pathogen that has gained a conscience, jumping between human hosts in the invented Eastern European city of Sarnov to find out who made you.

**Working title:** Host (placeholder)

**Core rule:** every person is both a weapon and a key.

**Design pillars**

- **Bodies are tools, and they are people.** Every host has a job, access, skills and a life. Using them is powerful and always costs something.
- **Hosts stay awake and talk.** They ask for favours (Bargains), argue, resist and remember you.
- **Evil is easier, but it erases the reason you started.** Power rises with ruthlessness while Humanity, your memories of who you were, falls.
- **The world keeps moving.** Schedules, routines and consequences continue while you fail, hide or sleep.
- **A small, dense city beats a huge empty one.** Believable routines matter more than map size.

**Setting and tone:** a grim, funny, strangely lovable post-Soviet city in permanent winter. Dark humour is local culture; nobody is surprised when an outbreak starts.

**Genre references:** GTA (open city, wanted level, vehicles), Prototype and Venom (body-hopping power fantasy), Hitman (infiltration through disguise).

## Protagonist and story

You play **Kemal Arslan** (placeholder), a night janitor of Turkish-Bulgarian family who worked at Meridian Biosciences. He noticed shipments that did not match the paperwork and a sealed floor lit at 3 a.m., and began copying files. Meridian turned him into **Subject 31**, the first of its engineered pathogens to keep a human mind. You wake as a lab rat in the basement, remembering only your name, a song, and a voice saying *“he won’t be missed.”*

The protagonist is an accident. Meridian did not plan for his consciousness to survive, and the company is as surprised as you are. What survived is the one thing they cannot measure or copy.

**Three acts**

| Act | Question | Quarter | What happens |
| --- | --- | --- | --- |
| 1 | Who was I? | Hill, then Blocks | You find your apartment rented out, your grave, and your sister Selin, who still calls your voicemail. You can infect her to be close to her, but you probably should not. |
| 2 | Who did this? | Zavod | You climb host by host from guard to scientist to executive. You learn there are 30 earlier subjects, and one of them, Subject 30, has been loose for years. |
| 3 | What am I now? | Port and Government, then the Confluence | You find your real body. It is alive, and someone else is driving it. |

**Three endings**

- **Cure:** expose Meridian and let yourself die, proving a mind can outlast the weapon.
- **Return:** take back the body Meridian kept alive for data. The question is whether it is still yours.
- **Plague:** forget you were ever human and become the weapon they wanted, by choice instead of design.

## Core loop

The moment-to-moment loop has five steps, and every mission, side quest and failure state plugs into it.

1. **Infect.** Take over a host by **bite** (fast, near-guaranteed, loud; a human bite triggers Panic instantly) or by **touch** (2 seconds of contact, quiet; the target must be asleep or distracted). Both methods work for any body, rat or human. Cough and blood are planned for later.
2. **Bargain.** The awake host asks for something. You accept or decline.
3. **Use.** Spend the host’s body, job, access and skills on your mission.
4. **Leave.** Exit before the host’s hidden timer runs out.
5. **Decide.** Leave clean, or take a Graft and damage the host permanently.

A typical mission: get into a military lab. You start as a pizza delivery guy, infect a receptionist, ride her to an office party, infect a drunk security chief at midnight and walk in with his badge. Or you infect a bus driver and crash through the front gate. The goal is that the player always asks “who is the right tool for this?”

**Infection methods in detail**

- **One choice for every body:** quiet and picky (touch), or fast and loud (bite). Rats and humans can both do either.
- **Touch contact time:** 2 seconds, fixed. While a ring fills you must stand still (no sprinting or shooting). The tension comes from the approach, not a longer clock.
- **Touch targets:** the target must be asleep or distracted. A rat on an awake person’s arm gets swatted. As a rat, you can crawl onto a sleeper’s chest and sit there without biting, which is the animal stealth route.
- **Awareness meter:** each touch target has one that rises while you touch them. If it fills before the ring does, the touch fails. Sleeping targets fill it much slower, but a light sleeper can still wake and scream.
- **What changes the meter:** approaching from the front raises it faster, and from behind keeps it low. A crowd slows it because people look sideways. Your host matters: a drunk bumping into someone at a bar barely registers, while a cop touching a stranger reads as odd.
- **Bite:** fast and near-guaranteed, works on anyone. As a human it spikes Panic immediately. The takeover takes about 1 second, and the bitten target screams and bleeds for a moment afterwards, so the scene draws attention.
- **On failed touch:** you keep your current host but lose the target. They shout or shove you off, nearby people turn and look, and Panic rises a notch. That person stays wary for the rest of the day.
- **Design intent:** touch is patience (you spend time), bite is noise (you spend Panic). A failed touch teaches the player to pick a different target or angle.

## Hosts and Bargains

Hosts stay awake while you control them. They talk in your head, argue, and sometimes fight for control. Willing and unwilling hosts differ: trust decides how much they give you.

A **Bargain** is a favour a host asks of you, and the player can accept or decline it.

- **Accept and deliver:** the host gives you something only they have, and Humanity rises.
- **Decline:** the host resists. Your aim shakes, their legs stall, or they shout for help at the worst moment.
- **Accept and break your word:** a large Power boost, but the host turns hostile and other hosts start hearing that you lie.

**Example Bargains**

| Host | Bargain | Reward |
| --- | --- | --- |
| Father | Pick up his son by 4 p.m. | His route past police checkpoints |
| Cop | Clear his dead partner’s name | He vouches for you when other cops get suspicious |
| Surgeon | Let her finish an operation | Heal any host you are in, once per day |
| Addict | Get him to rehab without using | Introduction to the city’s underground |
| Old man | Take him to his wife’s grave | No material reward. You recover one of your own memories. |

**Rules that keep Bargains from becoming fetch quests**

1. **Bargains collide with your mission.** The son is across town at 3:40 and the scientist you have hunted for a week leaves the country at 4:15. You may not make both.
2. **Some hosts lie.** “Take me to my daughter” may come from a man with a restraining order. Digging through his memories first costs time.
3. **Hosts remember you.** Treat one well and hours later he may call to warn you that people are looking for you.

**Host voices**

Hosts talk constantly, so dialogue runs on three layers instead of thousands of unique lines.

1. **Story lines (hand-written):** Bargains, key moments and the first meeting with each important host.
2. **Reactive barks (hand-written pools at launch):** each host has a profile (what they care about most, how scared they are, language and speech habits, trust in you). When something happens, such as speeding, shooting, ignoring their Bargain or nearing burn-out, the game picks a line from a pool that fits the profile. Runtime generation from the profile is a possible later upgrade.
3. **Idle chatter (rare):** short muttering with strict limits so it never becomes noise.

Trust changes the tone, from terrified, to bargaining, to cooperative. Near burn-out the voice slurs and fades. Accents and second languages come from the profile, so a panicking host slips into their first language.

**Voice delivery (no voice actors at launch):** lines appear as on-screen text, with a short per-host audio cue under each one (a mumble, breath or blip whose pitch and speed change with the person). It fits the idea that the host is a voice inside your head. Recorded or processed voices for the biggest story moments can be added later without changing the system.

## Leaving a host and Grafts

Leaving is a real decision. When you exit a host you choose between two options.

- **Leave clean:** the host recovers fully and remembers a blurry dream. You lose the skills and access you gained. They keep the trust you built and may help you later.
- **Leave with a Graft:** you keep one thing from the host, and the host pays for it permanently.

**Example Grafts**

| Host | What you keep | What it costs them |
| --- | --- | --- |
| Surgeon | Steady hands, medical knowledge | Tremors; she may never operate again |
| Cop | Marksmanship, badge access | Nightmares; he is flagged and loses the job |
| Father | His charm, his route knowledge | He forgets his son’s birthday |
| Addict | His street contacts | Relapse |

The cost always hits **what the host cared about most**, which the player learned during the Bargain. The game never warns “this will ruin him.” The player knows because the host said so.

**Rules**

1. **Limited slots.** The player carries about 3 Grafts at first and must choose which stolen parts of people to keep.
2. **Grafts leak.** A surgeon’s hands steady you, but you sometimes hear her voice. Too many Grafts erode your own identity.
3. **Grafted hosts return.** The tremoring surgeon may be a patient in a hospital you later need to infiltrate.
4. **Some Grafts are unavoidable.** A few story moments need skills with no clean route, so even a kind player keeps a few.
5. **Company traceability.** Meridian tracks former hosts. Every Graft is a thread they can pull.

**Language as a Graft.** Hosts speak many languages. Language is a soft mechanic: a translator’s Graft opens documents, people and districts, but a monolingual host never blocks the player.

## Humanity and Power

Two meters pull against each other. Ruthless actions raise one and drain the other.

| Meter | Rises with | Falls with | Effect |
| --- | --- | --- | --- |
| **Power** | Ruthless actions, broken promises, Grafts | Burn-outs and dormancy | New strains, more simultaneous hosts, longer control |
| **Humanity** | Delivered Bargains, clean exits | Burned-out hosts, Grafts, betrayal, killing | Memory. At low levels you forget your past, including your sister’s face. |

**Scaling.** Loss depends on how much the host trusted you. Betraying a stranger costs little. Betraying someone who trusted you for a week can cost a memory.

**Humanity also changes luck.** It affects where you wake after dormancy and how kindly the city treats a stray.

Being evil is easier and more fun, but it erases the reason the protagonist started.

## Burn-out and dormancy

Every host has a hidden timer. The tutorial makes it visible, and later the player learns to read it. A healthy host lasts longer than a tired one, stress and violence burn the clock faster, and some Bargains extend it.

**Stages of burn-out**

| Stage | When | What the player sees |
| --- | --- | --- |
| Warning | Last 20% of the timer | Fever, shaking hands, blurred vision. The host’s voice slurs and turns to begging. |
| Crash | Last 5% | Control slips. The host stumbles and drops things, and either helps you with their last strength or fights harder. |
| Burn-out | Zero | The host dies and you are thrown out. About 5 seconds of slow motion in which you can jump to anyone within coughing range. |

**Consequences of a burn-out**

- Humanity drops, scaled by how much the host trusted you.
- The host’s Bargain fails permanently.
- Any Graft from that host is lost.
- A body is found, which spikes Public Panic and gives the Company a fresh trace.
- The dead host’s family and coworkers can return later as story beats.

**Dormancy**

If nobody is in range when the timer ends, you go dormant and wake later in the nearest small, weak animal: a rat, pigeon, stray dog or cat. Animals have their own short timers, generous near people and brutal when isolated (the outskirts are the dormancy death zone).

- **Costs:** Power drops, your strain weakens for a while, and you cannot infect humans immediately. Animals pass you on only through bites, scratches or shared food.
- **Each animal plays differently.** A pigeon scouts from above, a rat travels vents and sewers, a dog can follow someone home.
- **Humanity changes your luck.** High Humanity wakes you near kind people. Low Humanity wakes you in a hungry street or among the Company’s lab pests.
- **Rare exception:** at high Humanity, dormancy may drop you into a sick or dying human, who is more powerful but already failing.

**The world keeps moving while you are dormant**

Time lost scales with the failure: hours near people, a day or two if isolated, longer at low Humanity. On waking, a short fragmentary “while you were gone” moment (overheard radio, a newspaper in a gutter, gossip) shows what changed.

- Bargains resolve without you, and some cannot be undone.
- The dead host’s body is found and his family grieves.
- Panic shifts and the Company advances, for example by interrogating former hosts.
- Scheduled events happen: the scientist leaves, the shipment moves.

**Fairness rules.** Nothing is permanently unwinnable, because a failed Bargain closes one door and opens another. Preparation can partly cover for you: leaving a message with a friendly host or arranging a handoff softens the gap.

## Pressure systems

The GTA wanted level has two layers. The public provides chaos, and the Company provides fear.

**Layer 1: Public Panic**

Panic rises with visible incidents (coughing in public, collapsing hosts, burned-out bodies) and falls when you clean up or lie low. Each quarter has its own Panic meter that feeds the citywide one. Chaos in the Blocks spreads slowly, while chaos in Government reaches the whole city at once.

| Level | City response | Effect on play |
| --- | --- | --- |
| 1. Rumors | Social media chatter, a local news segment | People stare |
| 2. Caution | Masks, sanitizer stations, temperature checks | Crowds are harder to use and touch infection is risky |
| 3. Alert | Checkpoints, restricted hospital entry | You need a host with the right badge or route |
| 4. Quarantine | Districts sealed, curfews | You are trapped in a quarter and need local connections |
| 5. Military | Hazmat teams, thermal drones | Anyone with a fever is shot or detained, including your hosts |
| 6. Vaccine | A countdown begins | A race to the end, or the final act |

Panic also changes Bargains: a scared father may refuse to leave the house, and a cop may arrest his own partner for coughing.

**Layer 2: The Company**

- **Hunters:** people infected with an earlier strain. Faster and cruder than you, and able to sense you nearby.
- **Sniffers:** drones and dogs trained to detect your signature.
- **Burners:** hosts the Company pre-infected as traps. Jumping into one is a cage.
- **Former hosts:** the Company tracks and interrogates them, and what they say leads back to you.

**How the layers interact**

1. The Company feeds fake outbreak stories to the media to keep the city scared, so Panic is partly their product.
2. You can use one against the other. Trigger a quarantine to trap Hunters, but you are trapped too.
3. Laying low drops Panic but gives the Company time to close in. You cannot hide from both.
4. The Company adapts to your habits. If you always hide in hospitals or leave by the metro, Hunters learn it.

## The Company: Meridian Biosciences

Meridian is publicly a respected research firm that makes vaccines and antivirals for half the region. Privately it is a vaccine monopoly whose real profit comes from outbreaks.

**Motive.** The Subject program began as a defence contract for a behaviour-controlling pathogen. Its leaders realised a controllable outbreak is the best business model there is: release it, panic the city, sell the cure. Subjects 1 to 30 were failed prototypes, and Subject 31 (you) was the first to keep a mind.

**Why Kemal.** He saw shipments that did not match the paperwork and a sealed floor lit at 3 a.m. A witness with no family and no status made a perfect test subject. He did have a sister.

**Leadership**

| Name | Role | Character |
| --- | --- | --- |
| Dr. Viktor Lindqvist | Founder and chief scientist | Believes he is saving lives and is sorry about the subjects. Does it anyway. The philosophical enemy of Act 1. |
| Marguerite Dubois | CEO | Never enters a lab. Works through lawyers, donors and the Ministry of Health. The corrupt enemy. |
| Director Aleksandar Rusev | Head of security | Runs the Hunters. Patient and personal. The physical threat. |

**What Meridian knows.** They do not know Kemal’s mind survived on purpose, because it did not. You are an accident, and the three leaders disagree about what to do with you: Lindqvist sees a breakthrough, Rusev a leak, Dubois a liability. Their tools were built for a mindless pathogen and do not expect you to plan, but they learn from your habits.

**Story consequences**

- Hunters and Burners carry earlier strains. They are what you could have been, and some still have their own Bargains that nobody ever answered. A late-game Hunter begging you for help is a planned scene.
- The vaccine at Panic 6 is a sale, not a rescue.
- In Act 1 Lindqvist works out you are aware and wants to talk, through a volunteer host who says calmly that he has been told you can hear him. It is a deal, not a trap, and the player cannot tell whether he is lying.
- Subject 30, who escaped, is still out there.

## The city of Sarnov

Sarnov is an invented post-Soviet city with no real country attached, in the way Liberty City is the idea of New York. It is concrete, grey and permanently wintry, funny in a dark way, and strangely lovable.

**Atmosphere**

- Panel-block housing estates, cracked playgrounds, stairwells that smell of cabbage and cigarettes, and a Soviet monument nobody knows what to do with.
- Slush, steaming manholes, overhead heating pipes, a half-frozen river that is half toxic.
- Old money beside new money: a glass tower next to a decayed opera house, a mall where a factory used to be.
- Failing infrastructure: broken trams, flickering streetlights, a beautiful but frightening metro.
- Crooked institutions: underpaid cops, a mayor with a yacht, a health system that runs on bribes.
- Names and signs mix languages. A few invented words recur (the beer, the tram line, the swear word) instead of imitating any real language.

**Geography.** Three rivers (placeholder names) flow into a confluence in the middle of the city, and one major river runs south to the port.

- **The Vel** from the west: cleaner and wealthier, runs past the hill.
- **The Mora** from the north: narrow and half-frozen, lined with squats.
- **The Dret** from the east: slow and polluted, runs through the factories.
- **The Sarna**: the main river, running south from the confluence.

**The four quarters** form a difficulty curve, so the story order matches the map order.

| Order | Quarter | Position | Hosts | Difficulty and feel |
| --- | --- | --- | --- | --- |
| 1 | **Hill** | North-west, between the Vel and the Mora | Students, doctors, tourists, scientists | Low. Weak security but many witnesses and phones, so Panic climbs fast. Stealth and infiltration. |
| 2 | **Blocks** | North-east, between the Mora and the Dret | Families, pensioners, shift workers | Low to medium. Few cops, but everyone knows everyone. Most Bargains live here. |
| 3 | **Zavod** | South-east, east of the Sarna | Workers, guards, smugglers, Burners | Medium to high. Hunters patrol and the Company stops hiding. Action and Company combat. |
| 4 | **Port and Government** | South-west, west of the Sarna | Dockers, politicians, executives, security | High. Armed security, clearance levels, connected hosts. Power and politics. |

The map is open, so a player can wander into Zavod early. Consequences gate progress, not walls. The Squats have no quarter: they live under the bridges and along the Mora, wherever the city forgets people.

**Signature places**

| Area | Places | Secret |
| --- | --- | --- |
| **Confluence** | Trei Ape Island: the unfinished Soviet House of Culture, visible from every quarter, with the Company’s real secret under its foundations | Entered only at the end |
| **Hill** | Vel University Hospital; Meridian Campus (glass research park, lab sub-level where you wake); the decayed Opera House | Old hospital steam tunnels link the lab to the metro |
| **Blocks** | Block 14 (your old building, Selin’s window on the 6th floor); the Sunday Market; the tram depot | Heating pipes run through every block, so a rat can cross the district underground |
| **Zavod** | Red Dawn Tractor Works; the rail yards; the Cold Store where Subject 30 was kept | A Hunter nest where infection has run wild for years |
| **Port and Government** | The docks; Ministry of Health; the Mayor’s villa | A bunker under the ministry built for exactly this kind of outbreak |

**Gameplay features of the city**

1. **Bridges are checkpoints.** There are six or seven crossings. At Panic 4 the city splits into four sealed pockets, and a trapped player needs a boat, a ferry pass or a sewer route.
2. **Three vertical layers.** Underground (sewers, metro, basements) for rats; street for cars and crowds; rooftops and sky for pigeons and scouting.
3. **Schedules.** People follow routines (the father collects his son at 4, the bar closes at 2, trams run on a learnable timetable). Bargains, missions and dormancy all depend on this.
4. **The city visibly changes with Panic,** from normal at level 1 to empty streets and soldiers at level 5.
5. **Radio Sarnov** narrates the city, joking about the flu early on and ending as a looping recorded message by Panic 5.
6. **Dormancy is local.** You wake in the quarter where you burned out, which can be a real problem when bridges are sealed.

## Cast

Names come from all over, because a city that was a crossroads has names from everywhere. All are placeholders. Each host gets a distinct voice: accent, slang, and swearing in a second language under stress.

| Name | Role | Notes |
| --- | --- | --- |
| Kemal Arslan | Protagonist, night janitor, Subject 31 | Turkish-Bulgarian family |
| Selin | His sister | Her name is the only one that sounds like home |
| Tomasz Wrona | First host, night security guard | Polish, 50s, former dockworker, needs insulin |
| Dr. Amara Okafor | Scientist | Nigerian-born, came for a research grant and stayed |
| Dr. Leila Haddad | Surgeon | Lebanese, trained abroad, runs the night shift |
| Inspector Dragan Petrović | Cop | Serbian, 40s, loyal to a dead partner |
| Mr. Ivanov | Old man | Ukrainian widower who speaks three languages badly |
| Dr. Viktor Lindqvist | Meridian founder | Chief scientist |
| Marguerite Dubois | Meridian CEO | Works through lawyers and the Ministry |
| Director Aleksandar Rusev | Meridian head of security | Runs the Hunters |

## Art direction and controls

**Camera and build**

- **On foot:** fixed isometric (2.5D, Diablo-style) camera. Walls and roofs fade so interiors and streets stay readable.
- **Driving:** the camera tilts smoothly toward straight top-down and pulls back as speed rises, then settles back to the angled view when you stop or get out. No hard cut.
- **Built in 3D** with a locked camera, so the angle is a setting and cars, crowds and lighting stay easy to rotate and light.
- **Vision cones** are visible on nearby people, so approaching from behind (the touch rule) is something the player can see and play.

**Look**

- Mostly cold and grey: concrete, slush, pale sky, with fog, steam and rain.
- Warm sodium-orange streetlights and lit windows are the only warmth, as pools of light in heavy shadow.
- One colour belongs to the protagonist, a sickly green or red that creeps in from the screen edges as Power rises and Humanity falls.

**Per-body views**

- **Rat:** low and tight, heavy blur, desaturated, with heat and smell cues.
- **Pigeon:** wide and bright, pulled back.
- **Human host:** clear view, with fear or fever tinting the edges.

**Controls (gamepad first)**

- Left stick moves, right stick faces and aims. The same scheme applies on foot and in vehicles.
- Infecting uses the facing direction to choose the target. Two separate buttons: one for touch (quiet) and one for bite (loud), so the player always chooses the method. Exact button mapping is still to decide.

## The first hour: Night Shift

The first hour teaches the full loop (infect, bargain, use, leave, choose) without the player noticing. It starts in the Hill, runs downhill through Old Town and across a bridge into the Blocks.

| Beat | Time | What happens | What it teaches |
| --- | --- | --- | --- |
| 1. The Rat | 0:00-0:08 | You wake as a lab rat in the basement, with fragments of memory. The rat is dying fast. A heartbeat upstairs is the only thing to aim for. | Movement, senses, the burn-out clock |
| 2. First Host | 0:08-0:18 | You bite Tomasz, the night guard. He speaks in your head, terrified, and asks you to fetch his insulin from his locker. The game lets you skip it. If you do, he fights you in the next beat. | You control him but he stays awake. Bargains exist, and declining has a cost. |
| 3. Every Person Is a Key | 0:18-0:30 | Tomasz’s badge does not open the lab floor, but Dr. Okafor’s does. Sneak, infect her, or lure her. In the lab a terminal shows Subject 31 (your face) and that Subject 30 is listed as escaped. | Choosing the right tool. The story hooks. |
| 4. The Company Shows Up | 0:30-0:40 | The terminal triggers an alarm. A Hunter arrives, moving fast and wrong, and can smell you. You steal a car and run for the gates. | Vehicles, the Company as a personal threat, host limits (Tomasz panics and grabs the wheel) |
| 5. First Taste of the City | 0:40-0:50 | Tomasz coughs in a petrol station and someone films it: Panic 1. Free roam opens. Optional leads: finish the insulin Bargain, follow the Subject 31 lead, or cause chaos. | Open-world freedom, the Panic icon |
| 6. The Choice | 0:50-1:00 | If the Bargain is done, Tomasz stabilises and trusts you. The first Graft choice appears: leave clean, or keep his knowledge of every building schedule and badge code in the city at the cost of his job and his daughter’s school fees. | Graft cost, made real because he told you about his daughter earlier |

**Closing scene.** At a payphone you dial a number you somehow remember. A voicemail answers in a girl’s voice, your sister’s. You do not speak. The Humanity meter appears for the first time, higher or lower depending on your choices. Last line: Subject 30 is still out there.

## Missions and game length

**Target length:** about 5 hours, open world. Story takes roughly 3 to 3.5 hours, and the rest comes from roaming, Bargains and Company missions.

**Three kinds of missions**

1. **Story missions:** authored, follow the three acts, required for progress.
2. **Bargains:** host side quests that appear inside other activities and can collide with story missions.
3. **Company missions:** optional pushes against Meridian (for example destroying a Burner nest). They reward Power and information and raise Panic.

**Story missions (8)**

| Quarter | Mission | Role |
| --- | --- | --- |
| Hill | 1. Night Shift | Compressed first hour: rat, Tomasz, the lab, the chase out (about 40 min) |
| Hill | 2. Visiting Hours | Enter the hospital through a patient or nurse and learn what Meridian did to Kemal’s body |
| Blocks | 3. Block 14 | Your old apartment, the new tenant, your grave |
| Blocks | 4. Selin | Reach your sister without infecting her. The emotional peak |
| Zavod | 5. Cold Store | Subject 30’s old cell |
| Zavod | 6. Red Dawn | Infiltrate the factory and meet the Hunter who begs you for help |
| Port and Government | 7. Ministry | The vaccine decision and the conversation with Lindqvist |
| Confluence | 8. Trei Ape | The finale and the three endings |

**Cut missions and where they went:** Down the Hill folds into the end of Night Shift’s chase. Sunday Market becomes a Bargain hub. Heating Season becomes the rat’s optional pipe route across the Blocks. The Burner becomes a findable Company mission. Customs and Quarantine become open-world events, with Quarantine triggering at Panic 4.

**Open-world structure**

- Hill and Blocks stay in fixed order, since they teach the game and the emotional story.
- After Selin, Zavod and Port and Government open in either order.
- The Confluence finale unlocks once the missions are complete, not by Panic level.
- Bargains and Company missions are always available and earn Grafts, Power and information that ease later missions.

## MVP plan

Build something simple and playable first, then fill it with more missions. The MVP is the Night Shift rat mission followed by free roam in the Hill quarter.

**In the MVP**

- **Night Shift:** the rat mission, ending in the chase out of the lab and then free roam (the “First Taste of the City” beat).
- **One quarter, the Hill:** a few streets, the hospital and the road down to the bridge. The bridge is the edge of the map for now.
- **Core systems:** isometric camera on foot that tilts smoothly to top-down in cars, gamepad controls, bite and touch infection, the host timer with burn-out, and driving.
- **About 8 to 10 hosts** with different jobs (nurse, cop, drunk, sleeping guard, commuter), each with a short profile and a few hand-written lines.
- **2 or 3 Bargains,** each with a clean-or-Graft choice, so the player runs the full loop more than once.
- **Panic levels 1 to 3,** with checkpoints appearing in the Hill as Panic rises.
- **Simple respawn on a bad burn-out:** wake as a rat near the spot where it happened.

**Not in the MVP**

- Dormancy’s time skip and the world moving on without you
- The Company beyond one scripted Hunter
- The other quarters and the other story missions
- Cough and blood infection
- Language Grafts

**Success test:** a player spends 20 to 30 minutes roaming the Hill, infects a few people, does a Bargain, makes a Graft choice, gets a little wanted, and wants to keep going.

## Engine and tools

- **Engine: Godot.** Chosen because it is free, light on memory and fast to iterate in, which suits an 8 GB MacBook Air M1 and a small team. It handles 3D, gamepad input and a stylized, foggy look well.
- **Language:** Godot offers GDScript (easy to learn) and C# through its .NET build. The lead has C# experience, so C# is an option. Check the current Godot docs for which version supports C# on Apple Silicon and for any export limits.
- **Considered and not chosen:** Unity (larger community and clearer console path, but heavier on 8 GB) and Unreal (overkill for this scope).
- **Hardware limits:** 8 GB RAM and a fanless laptop. Keep scenes small, build the Hill in pieces, use simple low-poly models and fake or baked lighting, close other apps while working, and do heavy exports in short sessions.
- **Consoles:** not possible from the Mac alone. Console export needs extra tooling and platform approval, so it is a later problem.

## Open questions and next steps

**Open design questions**

- [ ] Infecting launches with bite and touch only. Bite, cough, touch and blood were considered. Bite (fast, near-guaranteed, loud) and touch (2 seconds, quiet, needs a sleeping or distracted target) ship first, and both work for rats and humans. Cough (crowds, loud, spikes Panic) and blood (strongest grip, needs injury) are future work. Still to define: contact time, range and what happens when a target notices.
- [ ] Host voices are decided (see Hosts and Bargains). Still to define: the profile fields and the list of events that trigger barks.
- [ ] Should a late-game upgrade let the player aim where dormancy takes them, or should it always be involuntary?
- [ ] Is dormancy always an animal, or can a high-Humanity player sometimes wake in a sick or dying human?
- [ ] How many Graft slots does the player start with, and how does the number grow?
- [ ] What are Subjects 1 to 30, and where did each end up?
- [ ] How do the three rivers, the Squats and the metro connect on the map?

**Next design work**

- [ ] Art style, colour palette, music and sound of a grey winter city
- [ ] The organism’s abilities, strains and upgrades
- [ ] The other 30 subjects, starting with Subject 30
- [ ] Mission list per quarter and boss encounters
- [ ] Name and look of the game (Host is a placeholder)
