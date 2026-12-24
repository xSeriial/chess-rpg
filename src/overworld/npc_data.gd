class_name NpcData
extends Resource
## Who an NPC is. The same data can be used on several maps.

## A sheet from assets/characters in the layout of the player. Idle frames are optional.
@export var image: Texture2D
@export var dialogue: Dialogue
## Replaces the dialogue as soon as the step of the story is complete.
@export var later_dialogue: Dialogue
@export var later_step: StringName
## Replaces both as soon as this step is complete.
@export var last_dialogue: Dialogue
@export var last_step: StringName
## Given once, as soon as the step of the story is complete. The dialogue goes with it.
@export var gift: Item
@export var gift_step: StringName
@export var gift_dialogue: Dialogue
