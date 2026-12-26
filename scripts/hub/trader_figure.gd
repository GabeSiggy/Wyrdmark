class_name TraderFigure
extends HumanoidModel
## The person behind a market stall, made from the game's shared people parts.


func build(cloth: Color, hair: Color) -> TraderFigure:
	body_material = CharacterModel.mat(cloth)
	_humanoid(Color(0.8, 0.64, 0.52), 1.05, true)
	_hood(cloth.darkened(0.35))
	_beard(hair)
	for side in [-1.0, 1.0]:
		part(joints[&"head"], CharacterModel.ball(0.022), Vector3(0.06 * side, 0.07, -0.16), CharacterModel.mat(Color(0.08, 0.08, 0.1)))
	return self
