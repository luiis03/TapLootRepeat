extends GutTest


func test_accumulates_leftover_time() -> void:
	var step := FixedStep.new(0.1)
	assert_eq(step.advance(0.25), 2)
	assert_eq(step.advance(0.05), 1)
	assert_eq(step.advance(0.0), 0)


func test_huge_delta_is_capped_and_discarded() -> void:
	var step := FixedStep.new(0.1, 50)
	assert_eq(step.advance(30.0), 50)
	assert_eq(step.advance(0.0), 0)
