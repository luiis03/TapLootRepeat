# gdlint: disable=max-public-methods
# (cada test de GUT es un método público)
extends GutTest


func _n(value: float) -> BigNum:
	return BigNum.from_float(value)


func test_normalizes_mantissa_between_1_and_10() -> void:
	var n := _n(12345.0)
	assert_almost_eq(n.mantissa, 1.2345, 1e-9)
	assert_eq(n.exponent, 4)


func test_normalizes_small_and_negative_values() -> void:
	var n := _n(-0.05)
	assert_almost_eq(n.mantissa, -5.0, 1e-9)
	assert_eq(n.exponent, -2)


func test_normalizes_exact_powers_of_ten() -> void:
	for e in [3, 6, 15, 100]:
		var n := BigNum.new(1.0, e)
		assert_eq(n.mantissa, 1.0, "1e%d" % e)
		assert_eq(n.exponent, e)
	assert_eq(_n(1000.0).exponent, 3)


func test_zero_and_non_finite_become_zero() -> void:
	assert_true(_n(0.0).is_zero())
	assert_eq(_n(0.0).exponent, 0)
	assert_true(BigNum.from_float(INF).is_zero())
	assert_push_error("no finito")
	assert_true(BigNum.new(NAN, 5).is_zero())
	assert_push_error("mantisa no finita")


func test_from_string_supports_values_beyond_float_range() -> void:
	var n := BigNum.from_string("2.5e1000")
	assert_almost_eq(n.mantissa, 2.5, 1e-9)
	assert_eq(n.exponent, 1000)
	assert_almost_eq(BigNum.from_string(" 1234 ").to_float(), 1234.0, 1e-9)
	assert_almost_eq(BigNum.from_string("15E2").to_float(), 1500.0, 1e-9)


func test_from_string_rejects_garbage() -> void:
	assert_true(BigNum.from_string("abc").is_zero())
	assert_true(BigNum.from_string("1e2e3").is_zero())
	assert_true(BigNum.from_string("1ex").is_zero())
	assert_push_error_count(3)


func test_add_and_sub() -> void:
	assert_almost_eq(_n(950.0).add(_n(75.0)).to_float(), 1025.0, 1e-9)
	assert_almost_eq(_n(1000.0).sub(_n(1.0)).to_float(), 999.0, 1e-9)
	assert_true(_n(5.0).sub(_n(5.0)).is_zero())
	assert_almost_eq(_n(0.0).add(_n(7.0)).to_float(), 7.0, 1e-9)
	assert_almost_eq(_n(7.0).add(_n(0.0)).to_float(), 7.0, 1e-9)


func test_add_ignores_negligible_operand() -> void:
	var big := BigNum.new(1.0, 100)
	assert_true(big.add(_n(1.0)).equals(big))
	assert_true(_n(1.0).add(big).equals(big))


func test_mul_and_div_beyond_float_range() -> void:
	var a := BigNum.new(5.0, 200)
	var b := BigNum.new(4.0, 200)
	var product := a.mul(b)
	assert_eq(product.mantissa, 2.0)
	assert_eq(product.exponent, 401)
	assert_true(product.div(b).equals(a))


func test_div_by_zero_returns_zero() -> void:
	assert_true(_n(5.0).div(_n(0.0)).is_zero())
	assert_push_error("cero")


func test_power() -> void:
	assert_almost_eq(_n(2.0).power(10.0).to_float(), 1024.0, 1e-6)
	var huge := _n(10.0).power(500.0)
	assert_eq(huge.exponent, 500)
	assert_almost_eq(huge.mantissa, 1.0, 1e-6)
	assert_true(_n(0.0).power(3.0).is_zero())
	assert_eq(_n(0.0).power(0.0).to_float(), 1.0)


func test_power_of_negative_base_is_error() -> void:
	assert_true(_n(-2.0).power(2.0).is_zero())
	assert_push_error("negativa")


func test_log10() -> void:
	assert_almost_eq(BigNum.new(1.0, 300).log10(), 300.0, 1e-9)
	assert_eq(_n(0.0).log10(), -INF)


func test_compare() -> void:
	assert_eq(_n(5.0).compare(_n(3.0)), 1)
	assert_eq(_n(3.0).compare(_n(5.0)), -1)
	assert_eq(_n(3.0).compare(_n(3.0)), 0)
	assert_eq(_n(-5.0).compare(_n(-3.0)), -1)
	assert_eq(_n(-3.0).compare(_n(5.0)), -1)
	assert_eq(_n(0.0).compare(_n(-1.0)), 1)
	assert_eq(_n(0.0).compare(_n(0.0)), 0)
	assert_eq(BigNum.new(1.0, 50).compare(BigNum.new(9.0, 49)), 1)
	assert_eq(BigNum.new(-1.0, 50).compare(BigNum.new(-9.0, 49)), -1)
	assert_true(_n(2.0).is_greater_than(_n(1.0)))
	assert_true(_n(1.0).is_less_than(_n(2.0)))


func test_format_small_numbers() -> void:
	assert_eq(_n(0.0).format(), "0")
	assert_eq(_n(999.0).format(), "999")
	assert_eq(_n(12.5).format(), "12.5")
	assert_eq(_n(-42.0).format(), "-42")


func test_format_suffixes() -> void:
	assert_eq(_n(1500.0).format(), "1.5K")
	assert_eq(_n(2.0e6).format(), "2M")
	assert_eq(_n(3.25e9).format(), "3.25B")
	assert_eq(_n(4.0e12).format(), "4T")
	assert_eq(BigNum.new(1.0, 15).format(), "1aa")
	assert_eq(BigNum.new(1.0, 18).format(), "1ab")
	assert_eq(BigNum.new(1.0, 93).format(), "1ba")
	assert_eq(BigNum.new(-1.5, 3).format(), "-1.5K")


func test_format_rounding_jumps_to_next_suffix() -> void:
	assert_eq(_n(999999.0).format(), "1M")
	assert_eq(_n(999.999).format(), "1K")
	assert_eq(_n(999.999).format(true), "1e3")


func test_zero_to_negative_power_is_error() -> void:
	assert_true(_n(0.0).power(-1.0).is_zero())
	assert_push_error("negativo")


func test_format_scientific() -> void:
	assert_eq(BigNum.new(1.2345, 45).format(true), "1.23e45")
	assert_eq(BigNum.new(9.999, 45).format(true), "1e46")
	assert_eq(_n(-1500.0).format(true), "-1.5e3")


func test_format_falls_back_to_scientific_after_zz() -> void:
	assert_eq(BigNum.new(1.0, 3000).format(), "1e3000")


func test_to_string() -> void:
	assert_eq(str(BigNum.new(1.5, 3)), "1.5e3")
