# frozen_string_literal: true

require "test_helper"

class PythonUtilsTest < ActiveSupport::TestCase
  include WhatsOpt::PythonUtils

  setup do
  end

  test "should parse '[1,2,3]' as array of float" do
    assert_equal [1, 2, 3], str_to_ary("[1,2,3]")
  end

  test "should parse 'np.ones((2,3))' as array of float" do
    assert_equal [1.0] * 6, str_to_ary("np.ones((2,3))")
  end

  test "should raise exception when str is invalid" do
    assert_raises ArrayParseError do
      assert_equal [1.0] * 6, str_to_ary("[2,3")
    end
  end

  test "should parse various numeric expressions" do
    assert_equal [0.0, 0.0, 0.0], str_to_ary("np.zeros(3)")
    assert_equal [-1.5], str_to_ary("-1.5")
    assert_equal [3.14], str_to_ary("3.14")
    assert_equal [0.001, 2.0], str_to_ary("[1e-3, 2]")
    assert_equal [3.0, 3.0], str_to_ary("np.full(2, 3.0)")
    assert_equal [0.0, 0.5, 1.0], str_to_ary("np.linspace(0, 1, 3)")
    assert_equal [1.0, 2.0], str_to_ary("np.array([[1], [2]])")
  end

  test "should not execute shell command substitution" do
    Dir.mktmpdir do |dir|
      marker = File.join(dir, "marker")
      ["[\"$(touch #{marker})\"]", "$(touch #{marker})", "[`touch #{marker}`]", "[1]\nEOF\ntouch #{marker}\n"].each do |payload|
        assert_raises(ArrayParseError) { str_to_ary(payload) }
      end
      assert_not File.exist?(marker)
    end
  end

  test "should not evaluate arbitrary python code" do
    Dir.mktmpdir do |dir|
      marker = File.join(dir, "marker")
      os = "chr(111)+chr(115)"
      ["__import__('os').system('touch #{marker}')",
       "[__import__(#{os}).system('touch #{marker}')]",
       "np.array(open('/etc/passwd'))",
       "np.ones.__globals__",
       "np.load('#{marker}')"].each do |payload|
        assert_raises(ArrayParseError) { str_to_ary(payload) }
      end
      assert_not File.exist?(marker)
    end
  end

  test "should reject too large arrays" do
    assert_raises(ArrayParseError) { str_to_ary("np.ones((10**9,))") }
    assert_raises(ArrayParseError) { str_to_ary("np.zeros((100000, 100000))") }
    assert_raises(ArrayParseError) { str_to_ary("9**9**9") }
  end

  test "should escape dangerous python characters" do
    assert_equal "a__QUOTE__b", sanitize_pystring("a'b")
    assert_equal "a__HASHTAG__b", sanitize_pystring("a#b")
    assert_equal "a__DOUBLE_QUOTE__b", sanitize_pystring('a"b')
    assert_equal "a__BACKQUOTE__b", sanitize_pystring("a`b")
    assert_equal "a__EXCLAMATION__b", sanitize_pystring("a!b")
  end
end
