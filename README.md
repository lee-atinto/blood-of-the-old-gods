TITLE: Blood of the Old Gods

Category: Co-op, solo, survival, farm, mmorpg, rpg, and open world

Concept:
Blood of the Old Gods is a 2D pixel open-world game made first for Android players who enjoy farming, survival, building their own character, and solving puzzles. Players can explore a wide world either solo or with friends in co-op, gather resources, farm, and fight big world bosses. The game also features gacha cards and lets players explore each character's own story, while mixing in fun puzzles and character building.

Game Solo Developer: Lee Anthony D. Atinto

2D Game Artist: ELIE WORLDSMITH
	link itch.io - https://itch.io/profile/elie-worldsmith
	link official page - https://eliegs.com
	link X - https://x.com/eliegamestudio
	email - teecozylife@gmail.com

License Sprite:

My task to finish this day November 25, 2026
- create title for mobile game
- set folder for sprite and organize
- create hud for mobile
- set player
- set characters

task complete today
- the title of my mobile game (Blood of the Old Gods)
- already done making folder for sprites to use for my mobile game
- already create mobile_hud to control player movement (joystick), attack and skills button
- already set player a default character for testing
- character:
	1. street assassin
	- Normal Attack & Skills Stats and Details
		Normal Attack (trigger_normal_attack)
		- Range: 600.0 (Long range — matches Skill 1 and Skill 2)
		- Damage: 25.0 (Separate damage payload per hit/target)
		- Special Behavior: Holds the final animation frame for 15.0 seconds and triggers enemy hit/damage
		- VFX: vfx_normal_attack

		Skill 1 (trigger_skill_1)
		- Range: 600.0 (Long range — matches Normal Attack and Skill 2)
		- Damage: 0.0 (No damage)
		- VFX Stay Duration: Stays in world space for 5.0 seconds before fading out (skill_1_vfx_stay_duration := 5.0)
		- Status Effect: Blind applied to enemy for 20.0 seconds (duration: 20.0)
		- VFX: vfx_skill_1
		- Skill 1 (S1): 20.0 seconds

		Skill 2 (trigger_skill_2)
		- Range: 600.0 (Long range — matches Normal Attack and Skill 1)
		- Damage: 0.0 (No damage)
		- Status Effect: Lock skills and attack applied to enemy for 10.0 seconds (duration: 10.0)
		- VFX: vfx_skill_2
		- Skill 2 (S2): 25.0 seconds

		Skill 3 (trigger_skill_3)
		- Range: 100.0 (Short range — smaller than Normal Attack, Skill 1, Skill 2, and Skill 4)
		- Damage: 30.0
		- VFX: None ("")
		- Skill 3 (S3): 25.0 seconds

		Skill 4 (trigger_skill_4)
		- Range: 800.0 (Long range — larger than Normal Attack, Skill 1, and Skill 2)
		- Damage: 45.0
		- VFX: vfx_skill_4
		- Skill 4 (S4): 60.0 seconds

	2. silverstorm_frost
	- Normal Attack (trigger_normal_attack):
		- Range: Short range (90.0) | Damage: 25.0 (tumataas kapag naka-attack boost)

		Skill 1 (trigger_skill_1):
		- Shield only: 35.0 shield | Shield cooldown: 20.0s | Skill cooldown: 25.0s
		- Skill 2 (trigger_skill_2):
		- Shield: 20.0 shield | Shield cooldown: 15.0s | Skill cooldown: 35.0s
		- VFX: vfx_skill_2 (2.0x scale)

		Skill 3 (trigger_skill_3):
		- Damage: 0.0 (walang direct damage) | Skill cooldown: 30.0s
		- VFX: vfx_skill_3 (2.0x scale)
		- Buff & Synergy: +3% attack boost nang 30.0s + 2 hits per slowed enemy

		Skill 4 (trigger_skill_4):
		- VFX: vfx_skill_4 (6.0x scale) | Area radius: 240.0 | Skill cooldown: 60.0s
		- Damage & Effect: 200.0 area damage + 30.0 slow sa mga enemy lang na sakop ng area
	
	3. seraph
	- Normal Attack (trigger_normal_attack):
		- Range: 600.0 (Long range) | Damage: 30.0
		- VFX & Behavior: Maliit/direct projectile mula kay seraph papunta sa enemy; naka-stay sa first frame (frame 0) habang lumilipad at saka pa lang magsisimulang mag-play nang buo ang vfx_normal_attack animation at tatama pagdating sa target
		- VFX: vfx_normal_attack

		Skill 1 (trigger_skill_1):
		- Type: Self buff — Health Regen + Shield para kay seraph
		- Health Regen: 3.0 HP per second sa loob ng 10.0 seconds
		- Shield: 35.0 shield sa loob ng 15.0 seconds
		- VFX: vfx_skill_1 (2.0x scale)
		- Skill Cooldown (S1): 25.0 seconds

		Skill 2 (trigger_skill_2):
		- Range: 800.0 (Long range) | Area radius: 130.0
		- Damage: 35.0 area damage
		- VFX: vfx_skill_2 (2.0x scale) — nagla-landing sa enemy at may area damage
		- Skill Cooldown (S2): 30.0 seconds

		Skill 3 (trigger_skill_3):
		- Range: 800.0 (Long range) | Small Area radius: 95.0
		- Damage: 45.0 area damage (maliit lang ang area)
		- VFX: vfx_skill_3 (2.0x scale)
		- Skill Cooldown (S3): 30.0 seconds

		Skill 4 (trigger_skill_4):
		- Type: Solo heal para kay seraph
		- Heal: 25% ng max_hp
		- VFX: vfx_skill_4 (2.0x scale)
		- Skill Cooldown (S4): 60.0 seconds

My task to finish this day of November 26, 27, 28, and 29 2026
- add new tscn training or preview the characters skills and attack
- create a data for each character (skills, damages, effects, buffs, attack, and levels)
- add new 1st legendary character
- matching animation for attacks and skills
- add health_bar
- add damage, heal, and buffs label


1st legendary character name Sanctuary Guardian not done to develope
- normal attack - Azure Bolt
	- skill 1 - Sanctuary Blessing
	- skill 2 - Crytal Nova
	- skill 3 - Hexagon Ward
	- skill 4 - Sanctum Beam
	- skill 5 - Crystal Mending

task complete for almost 1 week
- add environtment for training ground and add dummy for preview skills, attack, effects, buffs, and damages
- my characters smooth animations(movements, skills, and attack) and make my characters balance stats, skill, buff, and debuff
- adding health bar for character and enemy
- damage label and heal_debuff_label animation
- street assassin and seraph has own data to put all skills, damages, effects, buffs, attack, and levels