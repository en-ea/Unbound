class_name UpdateLog
extends Control
## "Update log": what changed in each test build, newest first, so the owner can see on the phone what
## has landed. Opened from the title screen and from Settings. Add an entry at the top of ENTRIES with
## every published update.

const ENTRIES := [
	{"when": "23 Dec (evening)", "title": "A new character style, a better run, and a way home", "lines": [
		"Your look: tap New style at the top of the character screen. A new face, ten hairstyles, seven outfits, hats",
		"that fit, masks, scarves, capes and matching colours, all as pictures. The old one is untouched under Classic.",
		"Walking and running: a proper forward lean, longer strides, and the body tips into turns and stops.",
		"Settings > Game > Main village takes you home from anywhere (it's in the test menu too).",
		"The test menu opens without a code again, and Fresh village is back.",
		"The people of Sunreach and Fernhollow can be hurt, by your sword and by your powers.",
	]},
	{"when": "23 Dec (later)", "title": "Real fire, a new thumb dial and proper settings", "lines": [
		"Pyromancer: Flame Dash tears a wake of fire open behind you and hits each enemy as you go through it.",
		"Meteor burns a rune into the ground, then a flaming rock crashes down in a huge fireball that scorches the land.",
		"Cinderburst sends a wall of fire racing outwards: enemies are hit as it reaches them.",
		"Thumb Area: a new dial. Each flick has its own colour and symbol, and the middle shows what a tap will do.",
		"Powers are round buttons in every control type, bigger and easier to press. The stick has a new look too.",
		"Settings: sections on the left, switches, and pictures of the three control types.",
		"Fixed: on the computer, clicking an ability near someone no longer talks to them.",
	]},
	{"when": "23 Dec", "title": "The glow-up: living grass, real punch, a village square", "lines": [
		"The world: thick grass everywhere that sways in gusts and parts as you walk, a new sky with puffy",
		"clouds, a sun and stars, warmer sunlight, softer shadows, further views and pollen on the wind.",
		"Fights: your sword leaves a trail, blows flash and throw sparks, enemies buckle, the third hit of a",
		"combo lands harder, kills send the body flying, and the last kill swoops in and goes slow.",
		"The camera pulls back in a fight and slides round so your hat never hides the enemy.",
		"The village: a paved square with market stalls, a well, lanterns, flags, fences and smoking chimneys.",
		"At night the windows light up and the lanterns pool light on the ground.",
		"Too much for the phone? Settings > Lush grass turns the new grass off.",
	]},
	{"when": "5 Oct (later)", "title": "Cinder, tenants, waystones and the map, a fairer bow", "lines": [
		"Cinder, the Pyromancer's companion: a little fire spirit. As a Pyromancer, cook something at a campfire",
		"and she leaps out of the flames. She floats at your shoulder, lights the dark, and throws fire at what",
		"you're fighting. She grows with every fight won (up to level 5; from level 3 her fire sets enemies alight).",
		"Tenants: the houses you let now have people in them: Odo, Mira and Fen. Their mood sets the rent. Now",
		"and then they ask for something: bring it and talk to them inside for a tip and a happier tenant.",
		"Waystones: an old rune stone in each region. Walk up to wake it; at any woken one, Travel takes you",
		"to another. The map: tap the minimap (or Menu > Map, or M) to see the whole region, its places and",
		"villages, the gates, your home, where your quest wants you, and you.",
		"The bow is fairer: 15 m range, it only aims where you face, arrows fly straight (only a Perfect shot",
		"curves), wolves can dodge, it hits softer far away, and every shot costs stamina.",
		"Faster: villagers and bandits now draw in one go each (the village went from about 670 draw calls to 445).",
	]},
	{"when": "5 Oct", "title": "Grand Swoop Home, a real bow, homes to let", "lines": [
		"Own the Swoop Lodge? Do it up into the Grand Swoop Home (at your mailbox): a much bigger room, a",
		"bigger stash, longer Well Rested, and a lodger who pays rent every day (collect it at the mailbox).",
		"Your trunk is now a Stash: keep things at home to free up your bag. Sleep in your bed to wake Well",
		"Rested: 25% more XP and stamina comes back faster. Two new room feels (Swoop, Mill), seven new",
		"pieces of furniture (counter, barrel, flour sacks, weapon rack, cushioned bench, fig tree...).",
		"The village: the mill and three more houses you can walk into. Three are for sale: buy one and a",
		"tenant pays rent every day; do it up (Cosy, Fine) for more rent and nicer rooms. Use the sign by the door.",
		"The bow, rebuilt: HOLD Attack to draw (he really draws the string now), let go to shoot. The longer",
		"the draw, the harder; full draw goes through. Let go right at the flash and ting for a PERFECT shot.",
		"Arrows curve towards your target and stick in. Heavy is now a Triple Shot at up to three enemies.",
		"Sword and bow go on your back outside fights and when you chop, fish, ride, drag or talk.",
		"(They were sitting on your chest all along, which you could only see from the front. Fixed.)",
		"Elk taming works: sneak up while it grazes; if it looks up, FREEZE and it goes back to grazing.",
		"Calm works while it's listening too. Fishing: the fight is in the middle of the screen now, with",
		"how close the fish is, the line's tension and a tip, a big HOOK! on a bite, and a tidier screen.",
	]},
	{"when": "4 Oct", "title": "Living village, bows, elk riding", "lines": [
		"The village is rearranged round a green: houses face it, the campfire in the middle, a craft corner west.",
		"New villagers with a day of their own: Tomas the woodcutter, Elsa the cook, her daughter Nell, Bram the miller.",
		"They work, eat on the green at noon, sit by the fire in the evening and go home at night. Ask for their goods",
		"(they make more while they work) or give them gifts: they warm to you, sell cheaper, and give presents back.",
		"Three houses you can go into (Enter by the door): at night you'll find them at home.",
		"Bows (a first try): the Crystal Bow. The new Swap button (T) switches sword and bow. Attack shoots,",
		"Heavy draws a power shot that hits harder and goes through. Laptop: Shift sprints, click attacks, Space rolls.",
		"Taming: in the Highlands, sneak up on an elk unseen, press Calm and hold still. It's yours: it follows you",
		"everywhere (through gates too). Ride it and steer with the stick; hold sprint to gallop.",
	]},
	{"when": "4 Oct", "title": "Bounty boards", "lines": [
		"A bounty board in each region: the meadow village (by the path), Fernhollow, and Shepherd's Rest.",
		"Three jobs each: a hunt (kill wolves, boars, stags, bandits... in that region), a gather (bring items to",
		"any board) and a WANTED beast: a named elite (bigger, three times the health, hits harder) waiting somewhere.",
		"Take up to three. They show in your quest tracker (red BOUNTY tag) and the beam leads you there.",
		"Claim at any board for coins; wanted beasts also give a gear find. New jobs every in-game day.",
		"Renown (bounties done) unlocks bigger two- and three-star jobs that pay more. Higher regions pay more too.",
	]},
	{"when": "4 Oct", "title": "Shade rework, sturdier elk, wilder Highlands", "lines": [
		"Shade: Shadowstep is gone. New: Shadow Dance. Melt into shadow and flash between enemies, four cuts from",
		"new sides (one enemy alone takes all four), untouchable while you dance; the last cut is the deepest.",
		"The Shade's roll is now a slip through shadow: you turn dark and smoke trails off you (same timing as a roll).",
		"Fixed: your double sitting on your head, or sinking into the ground (and Switch dropping you in after it).",
		"The double looks better: a pulsing violet edge, smoke crawling up it, legs trailing off into smoke, wisps.",
		"The stags/elk are sturdier: deep chest, heavier neck and legs (same antlers).",
		"Stonecrest Highlands: boulder tors on the knolls, tall crags on the slopes, cairns along the path, old",
		"drystone walls over the hills, greener hollows, golden rises, bold heather and a ragged snow line.",
	]},
	{"when": "4 Oct", "title": "Story start (a first try at cutscenes)", "lines": [
		"New on the title screen: Story start. The opening plays in the game itself: the Long Night, a flight",
		"over the sleeping meadow, then you wake at dawn and Wren has a chore for you... until the stones wake.",
		"It has its own save, so your normal game stays as it is. Continue story picks it up again.",
		"Settings > Slide between buttons (Hilmi's idea): slide your thumb from one fight button onto another.",
	]},
	{"when": "4 Oct", "title": "Two new sword looks, a safer lab", "lines": [
		"From your pictures: the black Runeblade (gold guard, glowing runes) for Epic swords, and the Frost blade",
		"(a glowing crystal) for Legendary ones. Find one and it shows in your hand and on your back.",
		"Build lab > Sword look: try them on. It only changes the look in the lab.",
		"The lab is its own world now: leaving puts back your real items, gear, coins and class, and heals you.",
		"The sword on your back sits further off your body, so it no longer sinks into coats and cloaks.",
	]},
	{"when": "4 Oct", "title": "A third region: Stonecrest Highlands", "lines": [
		"The Whispering Wood's path now carries on past the standing stones, south to a new gate.",
		"Through it: windswept highlands of ochre grass and heather, bare rock, hardy pines and a snow-capped crag.",
		"Tougher wolves and stags, more iron, a cold tarn to fish, the Old Cairn Watch and the Shepherd's Rest.",
	]},
	{"when": "4 Oct", "title": "Fernhollow, the village in the wood", "lines": [
		"A second village in the Whispering Wood (west of the path, past the pond): homes grown from the trees.",
		"A sawn stump, a giant toadstool, a lantern inn with a leaning roof, a root house and the old stump house.",
		"Meet Hesk the innkeeper and Pip the mushroom forager. A campfire in the middle for cooking.",
		"Pyromancer passive, Kindled: hits land a third harder on burning foes, and you glow at night and in caves.",
	]},
	{"when": "4 Oct", "title": "A new class: the Shade", "lines": [
		"Born of the Long Night: shadows, doubles and knives in the back. Pick it at the shrine, or Settings > Class (testing).",
		"Shadowstep: blink behind the nearest enemy. Your next blow is an ambush, a heavy critical. (Replaced by Shadow Dance.)",
		"Mirage: a shadow double of you steps out as you slip back. Enemies go for it, it fights them, then it bursts.",
		"Switch: trade places with your double, shadow bursting at both ends. No double out? You burst and vanish.",
		"Unseen (passive): hits from behind land harder, and you're quieter. 12 talents, like Perfect Likeness and Twin Mirage.",
	]},
	{"when": "4 Oct", "title": "Fishing", "lines": [
		"Stand at the edge of any pond and press Fish. Wait, and when the bobber goes under, tap HOOK! fast.",
		"Then hold Reel to pull it in and let go to give line: keep the tension in the green band.",
		"Too tight and the line snaps, too slack and it slips off. Big and rare fish pull hard.",
		"8 fish: the meadow, the wood pond (a Ghost Koi only at night) and the cave pool. Plus an old boot.",
		"Your biggest of each is remembered. Grill bluegill, perch or trout at a campfire.",
	]},
	{"when": "4 Oct", "title": "A cave: Glimmerdeep", "lines": [
		"The Cave Mouth in the Whispering Wood is open now (in the south-west of the wood).",
		"Inside: a crystal hall with shard veins to mine, a still pool, a wolf den, and a hoard at the end.",
		"Rock between you and the camera turns see-through. The hoard fills up again after a while.",
		"Saving waits while you're down there. Close the game inside and you start at the mouth.",
	]},
	{"when": "4 Oct", "title": "New buttons", "lines": [
		"The fight buttons now sit in two rings round Attack, with icons. Abilities show the seconds left.",
		"Flicks (Compact) show their names only while your thumb is down, and light up the one you'll pick.",
		"Settings > Button layout: drag any button where you like it, make them all bigger or smaller, or reset.",
	]},
	{"when": "1 Oct", "title": "Fixes: build lab, smoother abilities, test buttons", "lines": [
		"The build lab shows again (the camera was rising 300 m into the fog). Leaving it still glides you down from the sky, now on purpose.",
		"Abilities shouldn't hitch the first time you use them: every fire and earth effect is shown once behind the loading screen.",
		"Test menu > Fighting: Call the Duskmaw (it comes for you right away), Make it night, Make it day.",
		"The pause menu fits a landscape screen without shrinking (that shrinking drew a thin white line on the buttons).",
		"The Moss-Cap Seeker is a cooler, deeper green, closer to its picture.",
		"Brakk the smith is rebuilt closer to his picture: chipped boulder stone in warm grey, with baked shading and glowing runes.",
	]},
	{"when": "1 Oct", "title": "Easier class testing, screens that fit", "lines": [
		"Settings > Class (testing): tap to switch class on the spot (Pyromancer, Delver).",
		"The test menu is sorted into sections (Class, Fighting, Items, Village and home). It has class buttons, a Talents screen button and Abilities ready now (no cooldowns). Enter the code once and it opens straight away after that.",
		"Screens that grew taller than the phone in landscape (the class screen, crafting and others) now shrink to fit, so Done and Close are always reachable.",
	]},
	{"when": "1 Oct", "title": "A new class: the Delver (Hilmi's miner)", "lines": [
		"The Delver fights with claws: quicker, lighter swipes than a sword (Heavy is a big hook). Choose it at the shrine's class screen, or Settings > Codes > Paladin > Become Delver. Switching class gives your talent points back.",
		"Burrow: sink into the ground and move fast under it. Nothing can touch you, and only a mound of earth shows where you are. Attack (it says Erupt) to burst out in an uppercut that throws everyone near into the air.",
		"While under, tap Burrow again (it says Drag) to drag the nearest foe down. A weak one is swallowed whole. A healthy one gets stuck waist-deep, so erupt right under it.",
		"Fault Line: rake the ground, and a crack races ahead throwing up stone spikes that launch everyone in the way.",
		"Sinkhole: the ground under a group caves into a pit that pulls them in and holds them, swallows the weak, then slams shut in a ring of stone.",
		"The class trait is Cracked: your hits leave glowing cracks. Cracked foes take more damage from you and are swallowed at higher health. A Delver also mines faster with a pickaxe.",
		"12 talents in four branches: Burrow, Fault Line, Sinkhole and Claws.",
		"Dragging is a little slower (1.3 m/s) so your feet match the ground.",
	]},
	{"when": "1 Oct", "title": "Dragging with weight, footsteps that match", "lines": [
		"Dragging a body: you face it, bent over with your hands on it, and step backwards. It comes in heaves with each step, lifts at the end you hold, scrapes along the ground and swings round behind you on a turn.",
		"Footsteps now follow your feet in every walk (normal, sneaking, dragging, running), so no more fast pattering when the walk is slow.",
	]},
	{"when": "30 Sep", "title": "More homes, a second inside, trophies", "lines": [
		"Six more houses to buy or move into: Storybook Cottage, Turret Cottage, Arch Cottage, Skep Cottage, Hull House and Gable House. Each card shows the house now.",
		"The inside is chosen apart from the house, and you can change it any time for free (the home screen at your mailbox):",
		"Layout: the Hearth Room (big fireplace at the back) or the new Bright Room (two tall windows at the back, the fire on the side wall). Furniture in the way moves aside.",
		"Feel: Cottage (painted panels), Lodge (warm planks) or Stone (fieldstone and whitewash). Any feel works with any house and layout.",
		"New furniture: the Stag trophy, made from Crown Antlers (sell a whole stag at the butcher to get them).",
	]},
	{"when": "30 Sep", "title": "Hunting: stags, bodies, the butcher and the ox cart", "lines": [
		"Stags graze out on the open grass (two herds in the meadow, two in the wood). They hear you walk and see you coming: sneak up, or the whole herd bolts. Hurt one up close and it may lower its antlers and charge (watch for the glint).",
		"Kills stay where they fall now (stags, boars, wolves). Walk up and Take: Carve here (meat and hide now), Drag it, or put it Into the cart.",
		"Dragging is slow and you can't fight, roll or sprint. Drop it to defend yourself (a hit knocks it loose too).",
		"The butcher's rack is on the west side of the village. Sell a whole body there for more coins and the good parts: a stag gives Crown Antlers, a trophy.",
		"Bodies rot: fresh for 3 minutes, then worth less, then gone. Flies come as they turn.",
		"Leave a body alone and crows come down to peck at it, then wolves come to eat. Both make it rot faster. Leave one in the village and someone will take it.",
		"The ox cart is parked by the butcher. Ride it (steer with the stick), load up to three bodies, sell the lot at the rack. It follows you through the gate to the Whispering Wood.",
		"Three bodies left close together out in the open at night call something up: the Duskmaw. Its body is too big to drag.",
		"New job from Wren: The Harvest Supper (bring her a whole stag).",
	]},
	{"when": "30 Sep", "title": "Pyromancer talents", "lines": [
		"Menu > Class > Talents: 12 talents in four branches (Flame Dash, Meteor, Cinderburst, Kindling), learned top to bottom.",
		"Points: one from the shrine and one more for every combat level. Menu > Class shows how many you have to spend.",
		"Reset is free, so you can try different builds.",
		"Highlights: Flashpoint (your dash ends in a blast), Twin Stars (a second meteor), Chain Reaction (explosions set off more explosions), Rekindle (burning kills bring your abilities back sooner).",
		"Test: Settings > Codes > Paladin > '+5 talent points'.",
	]},
	{"when": "30 Sep", "title": "Controls, quests, Cinderburst", "lines": [
		"Buttons stay put now: Attack, Heavy, Parry, Roll and Sneak are always in the same spots (no more waiting for them to pop up). Attack always works, even swinging at the air.",
		"Settings > Buttons > Compact: hides Heavy and Parry. Flick Attack up for a Heavy, left to Parry.",
		"Your sword rides on your back and comes out in a fight, then goes back a few seconds after. Settings > Sword > Always in hand keeps it out.",
		"New Pyromancer ability, Cinderburst (14 s): a ring of fire sets everyone round you alight. Anyone already burning explodes, spreads the fire, and sends a spark back that heals you. Set them burning with Flame Dash or Meteor first, then pop them.",
		"Quests: the tracker says STORY or JOB, how far to go, and a golden beam plus a gold diamond on the minimap show the way (to the gate first if it's in another region). The – button folds it small.",
		"Tap the tracker (or Menu > Quests) for the quest log: what each quest is about, the steps so far, and which one to follow.",
		"Bag: Drop (and Drop all) for any item. Quest items can't be dropped.",
		"Sneaking is quiet now: soft, slow, muffled steps.",
	]},
	{"when": "30 Sep", "title": "The story begins: the shrine and the Pyromancer", "lines": [
		"Top-left says 'A Strange Hum': the standing stones on the meadow hill are humming. Walk up to them.",
		"The shrine wakes: a pillar of light, a deep chord, a few words, then the class screen. The Pyromancer is open; the other three paths are sealed until later in the story.",
		"Flame Dash (5 s): burst through enemies in a streak of fire. You can't be hit mid-dash (time it as a blow lands for a perfect dodge too). Everything you pass through catches fire, and the ground behind you burns.",
		"Meteor (12 s): a glowing ring marks the nearest enemy, then a burning star crashes down. Huge damage, throws them back, breaks shield guards, and leaves the ground on fire.",
		"Burning enemies take damage over time (orange numbers).",
		"The ability buttons sit above Heavy, and their rings refill as they cool down. Menu > Class shows your path again.",
		"Quick test: Settings > Codes > Paladin > 'Become Pyromancer' (or 'Reset story (shrine)' to see the shrine wake again).",
	]},
	{"when": "30 Sep", "title": "Morrow's job: The Black Seal", "lines": [
		"Morrow (by the spawn, with the skull staff) has a dark job for you: kill Varek, leader of the Red Hand bandits, and bring back the black seal he wears. For Morrow. Not the trader.",
		"Reward: coins and an Epic sword. His last words about the seal are worth reading.",
	]},
	{"when": "30 Sep", "title": "The Red Hand bandits", "lines": [
		"A bandit camp in the east of the Whispering Wood (look for the red dots on the minimap, and 'Red Hand Camp'): a stake wall with a gate on the west and a gap at the back, tents, a lookout, and 7 bandits plus their leader Varek.",
		"Cutthroats: swords, 2 to 3 hit combos, they block some hits from the front and strike back if you keep swinging into their guard.",
		"Shield bandits block everything from the front. Get behind them, or break the guard with a Heavy blow.",
		"Archers keep their distance and shoot. Each shot has a glint first: roll through it or parry it. They back off if you close in.",
		"Only 2 bandits attack at once. The others circle round behind you, so keep moving.",
		"Varek: a duelist with long combos and a dashing lunge. He reads button-mashers and parries them. At half health he roars, calls the whole camp, and gets faster. Boss music.",
		"Bandits drop coins and Red Hand Rags (the trader buys them), and sometimes gear. The dead come back if you stay away long enough.",
		"Test them one at a time in the Build lab (Bandit, Shield bandit, Bandit archer, Varek).",
	]},
	{"when": "30 Sep", "title": "Sneaking", "lines": [
		"New Sneak button (C on a keyboard): crouch and creep. It's slower, and bandits only see you from close up. Sprinting stands you up.",
		"Bandits see in a cone in front of them, not through walls or tents, and less far at night. They hear you run, sprint or fight.",
		"A '?' over a bandit's head fills up while they notice you. At '!' they shout and the camp comes.",
		"Get close behind an unaware bandit and the action button says Takedown: one quiet blow. On Varek it takes half his health and wakes him.",
		"A bandit who sees a body comes to look. Pick your order.",
	]},
	{"when": "30 Sep", "title": "Parry and perfect dodge", "lines": [
		"New Parry button in fights (R on a keyboard). Press it just as a blow lands (the glint is your cue): PARRY! The enemy is knocked off balance and stunned, and your next hit is a double-damage counter.",
		"Press it too early or late and you still block, but it costs stamina and shoves you back. Run out of stamina and your guard breaks.",
		"Perfect dodge: roll at the very last moment before a hit lands and time slows down (blue tint). Your next hit is a double-damage counter.",
		"Stunned enemies take double damage from every hit.",
		"Enemies no longer give up their attack when you roll or blink after a hit. They keep coming, so fights are harder.",
	]},
	{"when": "30 Sep", "title": "Fights feel better", "lines": [
		"No more slow-mo walking after you swing: a swing only holds you until the blow lands. Push the stick after that and you move at full speed straight away.",
		"Damage numbers pop up on every hit. Critical hits are big and gold, with a sharp ring.",
		"Kills land with a deep boom and a harder shake. The last enemy of a fight goes down in a moment of slow motion.",
		"Level-ups get a big LEVEL UP banner, a fanfare and a burst of gold sparks around you.",
	]},
	{"when": "30 Sep", "title": "Loot shines", "lines": [
		"Rare, Epic, Legendary and Mythic gear lands with a flash and a ring of sparks in its colour, plus a chime.",
		"Legendary and Mythic shake the ground and shout their rarity.",
		"Chests with gear inside burst open in that gear's colour.",
	]},
	{"when": "30 Sep", "title": "Music", "lines": [
		"The game has music now: a gentle folk tune in the village, a calm one out in the meadow, a mysterious one in the Whispering Wood.",
		"When an enemy comes for you it switches to a fight tune, then drifts back once you're safe (a boss tune is ready for bosses).",
		"Quieter at night and indoors. Settings has a Music on/off switch.",
		"All tracks are free public-domain (CC0) music.",
	]},
	{"when": "30 Sep", "title": "Update log", "lines": [
		"This screen. Every test build adds what changed at the top.",
	]},
]


static func open(parent: Node) -> void:
	var log := UpdateLog.new()
	parent.add_child(log)
	FitToScreen.watch(log)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel())
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(760, 600)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	UIStyle.label(column, "Update log", 30)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 18)
	scroll.add_child(list)
	for e: Dictionary in ENTRIES:
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 12)
		list.add_child(head)
		var t := UIStyle.label(head, e["title"], 24)
		t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
		UIStyle.label(head, e["when"], 18, true)
		for line: String in e["lines"]:
			var l := UIStyle.label(list, "•  " + line, 19)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(700, 0)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(footer)
	UIStyle.button(footer, "Close", Vector2(140, 50)).pressed.connect(queue_free)
