--!strict
-- Only the lines that change. Every line not listed here stays exactly as in the live NPC
-- scripts. story[n] replaces page n of that NPC's existing story. Approved by the owner, 2026-12-22.
return {
	approved = true,
	MissingCatch = {
		offer = "My fish keep disappearing... a Spirit Wolf has been eating them all! Could you help me get my revenge and drive it off?",
		accepted = "Ha! I knew you had a good heart. It prowls near the lake. Beat that Spirit Wolf and come back to me!",
		ready = "You beat the Spirit Wolf?! My fish are safe at last! Thank you, friend.",
		thanks = "As thanks, take this Forest Capsule. And I had the key to Bram's cabin all along... go on, it's open to you now.",
		story = { [8] = "But his pet can't be caught with any ordinary capsule. Only a Forest Capsule, made from the heart of the forest, can capture it." },
		storyEnd = "That's all I know, friend. Keep that Forest Capsule safe. You'll need it.",
	},
	LastDrop = {
		what = "My canteen... I lost it crossing the dunes. A Sand Wyrm burst out of the sand, I ran, and everything I owned fell behind me...",
		accepted = "Bless you... Follow what I dropped in the sand. Find my canteen, and I might just live...",
		active = "Still... so thirsty... My things are scattered out in the dunes. The canteen can't be far from them...",
		ready = "My canteen! And it's still full! I can drink at last!",
		thanks = "Ahh, I feel alive again! Take this Desert Capsule. And the way into the Pyramid... I'll show you. It's open to you now.",
		story = { [4] = "It even cursed the Sand Wyrm with its own endless thirst. That's why the poor beast went after my canteen." },
		storyEnd = "That's all I know. Keep that Desert Capsule close. Stay hydrated, friend!",
	},
	FrozenTrial = {
		accepted = "Then prove the cold can't stop you. Valkyra waits by the frozen lake. She'll freeze your pet before you even start, and your bag stays shut. That's the trial.",
		active = "Valkyra is still waiting by the lake. No items, no tricks. Beat the cold and come back.",
		ready = "You're still standing?! Forty winters, and I've never seen anyone beat the Frozen Trial like that!",
		thanks = "You've earned this Frozen Tundra Capsule, friend. The igloo is open to you now. And ask me about Mr. Frost sometime...",
		story = { [8] = "But his pet can't be caught with any ordinary capsule. Only a Frozen Tundra Capsule, forged in the cold of this very lake, can hold it." },
		storyEnd = "That's the whole story. Hold on to that capsule. Keep warm out there, friend!",
	},
	RoyalRelic = {
		what = "Tired? I haven't slept in weeks! There's a royal relic lost out in the ruins, and a Phantom Steed gallops around it all night, neighing like a thunderstorm.",
		accepted = "You'd fetch it? Ha! Brave or foolish, I can't tell which. Look in the old chapel, where the great bell fell. Bring the relic back and let an old man sleep!",
		active = "Still no relic? Look in the old chapel, where the great bell fell. The king's horse still keeps watch there.",
		ready = "The royal relic! Hah! Tonight I'll sleep like a baby... a very old, very wrinkly baby.",
		thanks = "Here, some coins and my last Royal Capsule. The castle gate will open for you now. And ask me about Sir Gareth sometime...",
		story = { [7] = "But I remember the king. I was his stable master for forty years. That Phantom Steed you faced? It was his horse, still guarding what he left behind." },
		storyEnd = "Don't tell anyone about that capsule, it was under my mattress all these years. Now let an old man rest.",
	},
}
