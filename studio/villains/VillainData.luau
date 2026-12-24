--!strict
-- ReplicatedStorage.Villains.VillainData (2026-12-18): the four interior NPCs are the biome villains (bosses).
-- Talking to one plays a menacing scene in CinematicDialogue that reveals what they did and ends with a
-- battle challenge. The battle itself is NOT made yet: "Let's battle!" only shows "BATTLE COMING SOON"
-- (VillainServer toast). Only the biome capsule can catch the villain's pet (Traveler's Shop).
-- Used by VillainServer / VillainClient (Bram, Old Mummy, Sir Gareth) and MrFrostClient (Mr. Frost).
local D = {}

D.TALK_DISTANCE = 16 -- server check for the challenge
D.BATTLE_OPTIONS = { "Let's battle!", "Not yet." }
D.COMING_SOON = "BATTLE COMING SOON"

export type Villain = {
	id: string,
	interior: string, -- Workspace.Map.Interiors.<interior>.QuestNpc
	name: string,
	title: string,
	biome: string,
	capsule: string, -- ReplicatedStorage.Assets.Capsules / ShopData id
	scene: { { string } }, -- { his line, the player's answer }
	challenge: string, -- last line, answered with BATTLE_OPTIONS
	accept: string, -- after "Let's battle!" (then the toast)
	decline: string, -- after "Not yet."
}

D.Villains = {
	Cabin = {
		id = "Cabin",
		interior = "CabinInterior",
		name = "Bram",
		title = "The Lumberjack",
		biome = "Forest",
		capsule = "LeafCapsule",
		scene = {
			{ "Well, well. Somebody finally found my cabin. Wipe your boots... the sawdust is the only clean thing in here.", "Are you Bram, the lumberjack?" },
			{ "Bram the lumberjack. Bram the forest keeper. That's what they called me, before I learned what a forest is really worth.", "Worth?" },
			{ "Every tree out there is a plank, a wall, a coin. So I cut. Tree after tree. Where my axe passes, nothing grows back.", "The streams are drying up! The critters are fleeing!" },
			{ "Let them flee. The Fisherman whines about his fish too. Fish don't pay for log walls.", "Log walls...?" },
			{ "My walls. They block every old path out of the Forest. Nobody leaves my woods unless I say so.", "You're trapping everyone in here!" },
			{ "And my pet guards every wall. No ordinary capsule can hold it. Only a Forest Capsule, from the heart of the forest... and soon there won't be any heart left.", "I'll stop you, Bram." },
		},
		challenge = "Stop me? Ha! Then call your pets, little sapling. Let's see if you snap like a twig.",
		accept = "That's the spirit. Come back when your pets are ready... I'll keep my axe sharp.",
		decline = "That's what I thought. Run back to your Fisherman. My axe will still be sharp when you return.",
	},
	Pyramid = {
		id = "Pyramid",
		interior = "PyramidInterior",
		name = "Old Mummy",
		title = "The Tomb Curse",
		biome = "Desert",
		capsule = "SandCapsule",
		scene = {
			{ "Mmmh... footsteps. Living footsteps. It has been a long time since something warm walked into my tomb.", "Are you the Old Mummy?" },
			{ "Three thousand years I've guarded this tomb. Three thousand years of sand in my bandages. Do you know how thirsty that makes you?", "Is that why the oasis dried up?" },
			{ "Every spring, every oasis, every drop. I drink them all through the roots of the dunes. Water keeps these old bones from crumbling to dust.", "The Thirsty Man almost died!" },
			{ "One more dry husk for my desert. And the Sand Wyrm? I cursed it with my thirst. It serves me well.", "You're killing the whole desert!" },
			{ "The desert is mine. When it is dry enough, the sand will swallow the Forest, the Ice, the Kingdom... and the whole world will be one great tomb.", "Not if I can help it." },
			{ "Brave little thing. My pet sleeps in the sarcophagus behind me. No ordinary capsule can bind it. Only a Desert Capsule, made from these cursed sands.", "Then I'll catch it." },
		},
		challenge = "Catch it? Mmmh... then come closer, and let my curse taste your pets.",
		accept = "Yesss... come back when you are ready. The sand is patient. So am I.",
		decline = "Run, then. Run out into the heat. The desert will bring you back to me... dry.",
	},
	Castle = {
		id = "Castle",
		interior = "CastleInterior",
		name = "Sir Gareth",
		title = "The Ghost Knight",
		biome = "Kingdom",
		capsule = "RoyalCapsule",
		scene = {
			{ "Halt. Few find their way into these halls... and fewer still remember the way out.", "Sir Gareth? The ghost knight?" },
			{ "Once I was the king's own knight. I swore to guard his throne. Then I wanted to sit on it.", "You betrayed the king?" },
			{ "With my last breath I cursed the crown. Now all who walk this land forget. The king's name. His face. Even that he ever lived.", "That's why it's called the Forgotten Kingdom!" },
			{ "Forgotten, and mine. The Old Man in the village still clings to his memories. Stubborn. It won't last.", "And the Phantom Steed?" },
			{ "The king's horse. Still galloping through the streets, searching for a master no one remembers. Pathetic... and loyal.", "You'll pay for this, Gareth." },
			{ "My pet feeds on memories. Each night it drinks a little more of the kingdom. No ordinary capsule can hold it. Only a Royal Capsule, forged from the gold of the old crown.", "Then I'll find one and catch it." },
		},
		challenge = "Then draw your pets, traveller. Before you forget why you came.",
		accept = "So be it. Return when you are ready... if you still remember the way.",
		decline = "Go, then. By morning you may not even remember my name.",
	},
	Igloo = {
		id = "Igloo",
		interior = "IglooInterior",
		name = "Mr. Frost",
		title = "The Snowman",
		biome = "Ice",
		capsule = "FrostCapsule",
		scene = {
			{ "Ah... a visitor. Come in, come in. Mind the statues. They're my favourite part of the collection.", "Statues...? Those are pets!" },
			{ "Of course they are. Look at them. No more growing old, no more fear, no more running. Perfect. Forever.", "You're the one freezing the pets!" },
			{ "Guilty. Everyone thinks I'm a harmless little snowman. That's what makes it so easy.", "Let them go!" },
			{ "Let them go? Out there they melt, they get lost, they grow old. In here they stay perfect. I'm keeping them safe.", "The Saber Tooth ran away from you." },
			{ "That one got away... for now. And my own pet? Its breath freezes a heart before it can beat twice.", "I'll catch your pet." },
			{ "Catch it? Ha! No ordinary capsule could hold it. Only a Frozen Tundra Capsule... and you'll never get one.", "I'll get one. And I'll beat you." },
		},
		challenge = "Brave words for something so warm. Come then... let's see how your pets look as statues.",
		accept = "Wonderful. I'll clear a space in my collection for you.",
		decline = "Run along, then. My collection can wait. It always does.",
	},
} :: { [string]: Villain }

D.Order = { "Cabin", "Pyramid", "Castle", "Igloo" }

return D
