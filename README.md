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
	- street assassin
	- Normal Attack & Skills Stats and Details
		Normal Attack (trigger_normal_attack)
		- Range: 600.0 (Long range — matches Skill 1 and Skill 2)
		- Damage: 25.0 (Separate damage payload per hit/target)
		- Special Behavior: Holds the final animation frame for 15.0 seconds and triggers enemy hit/damage
		- VFX: vfx_normal_attack

		Skill 1 (trigger_skill_1)
		- Range: 600.0 (Long range — matches Normal Attack and Skill 2)
		- Damage: 0.0 (No damage)
		- VFX Stay Duration: Stays in world space for 5.0 seconds before fading out 		(skill_1_vfx_stay_duration := 5.0)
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

	silverstorm_frost
		Normal Attack (trigger_normal_attack):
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