class_name TrainerData
extends NpcData
## Someone who wants to play chess. The dialogue is the challenge, and later_dialogue follows
## after the win of the player.

## The game that starts after the dialogue. Its win_step has to be the later_step.
@export var challenge: DialogueChoice
