require 'minitest/autorun'
require_relative '../windows/precision'

class WindowsPrecisionTest < Minitest::Test
  def test_only_decorates_unprotected_float_arithmetic_once
    source = <<~SPV
      OpDecorate %1 NoContraction
      %1 = OpFMul %3 %4 %5
      %2 = OpFAdd %3 %4 %5
      %6 = OpIAdd %7 %8 %9
      %10 = OpExtInst %3 %11 Fma %4 %5 %2
    SPV
    out = WindowsPrecision.protect(source)
    assert_equal "OpDecorate %2 NoContraction\n" + source, out
    assert_equal out, WindowsPrecision.protect(out)
  end
end
