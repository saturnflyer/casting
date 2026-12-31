require "test_helper"
require "open3"

module AnyWay
  def which_way
    "any way"
  end

  def way_with_args(one, two, &block)
    [one, two, block&.call].compact.inspect
  end

  def way_with_keyword_args(one:, two:, &block)
    [one, two, block&.call].compact.inspect
  end
end

module ThisWay
  include Casting::SuperDelegate

  def which_way
    "this way or #{super_delegate}"
  end

  def way_with_args(one, two, &block)
    [one, two, block&.call].compact.inspect
  end

  def way_with_keyword_args(one:, two:, &block)
    [one, two, block&.call].compact.inspect
  end

  def no_super
    super_delegate
  end
end

module ThatWay
  include Casting::SuperDelegate

  def which_way
    "#{super_delegate(ThatWay)} and that way!"
  end

  def way_with_args(one, two, &block)
    super_delegate(one, two, block&.call).compact
  end

  def way_with_keyword_args(one:, two:, &block)
    [one, two, block&.call].compact.inspect
  end
end

describe Casting, "modules using delegate_super" do
  it "call the method from the next delegate with the same arguments" do
    client = TestPerson.new.extend(Casting::Client)
    client.delegate_missing_methods
    client.cast_as(AnyWay, ThatWay, ThisWay)

    assert_equal "this way or any way and that way!", client.which_way
  end

  it "passes arguments" do
    client = TestPerson.new.extend(Casting::Client)
    client.delegate_missing_methods
    client.cast_as(ThatWay, ThisWay)

    assert_equal %(["first", "second", "block"]), client.way_with_args("first", "second") { "block" }
  end

  it "passes keyword arguments" do
    client = TestPerson.new.extend(Casting::Client)
    client.delegate_missing_methods
    client.cast_as(ThatWay, ThisWay)

    assert_equal %(["first", "second", "block"]), client.way_with_keyword_args(one: "first", two: "second") { "block" }
  end

  it "works when GEM_HOME is not set" do
    lib = File.expand_path("../lib", __dir__)
    script = <<~RUBY
      require "casting"
      module Base
        def greet = "hello"
      end
      module Formal
        include Casting::SuperDelegate
        def greet = super_delegate + " there"
      end
      client = Object.new.extend(Casting::Client)
      client.delegate_missing_methods
      print client.cast_as(Base, Formal).greet
    RUBY
    env = {"GEM_HOME" => nil, "RUBYOPT" => nil}
    output, _status = Open3.capture2e(env, RbConfig.ruby, "-I", lib, "-e", script)

    expect(output).must_equal "hello there"
  end

  it "finds private and protected methods in the next delegate" do
    base = Module.new do
      protected def hidden = "protected"
      private def secret = "private"
    end
    role = Module.new do
      include Casting::SuperDelegate

      def hidden = "#{super_delegate} role"
      def secret = "#{super_delegate} role"
    end
    client = TestPerson.new.extend(Casting::Client)
    client.delegate_missing_methods
    client.cast_as(base, role)

    expect(client.hidden).must_equal "protected role"
    expect(client.secret).must_equal "private role"
  end

  it "does not treat null objects as defining the method" do
    client = TestPerson.new.extend(Casting::Client)
    client.delegate_missing_methods
    client.cast_as(Casting::Null, ThisWay)

    expect { client.no_super }.must_raise(NoMethodError)
  end

  it "raises an error when method is not defined" do
    client = TestPerson.new.extend(Casting::Client)
    client.delegate_missing_methods
    client.cast_as(ThisWay)

    err = expect {
      client.no_super
    }.must_raise(NoMethodError)

    expect(err.message).must_match(/super_delegate: no delegate method [`']ThisWay#no_super' for \#<TestPerson:\dx[a-z0-9]*> from /)
  end
end
