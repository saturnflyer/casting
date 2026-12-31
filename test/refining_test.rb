require "test_helper"

if Casting.respond_to?(:refining)
  module RefiningRoles
    module Greeter
      def greet
        "Hi, #{name}"
      end
    end

    module Louder
      def name
        super.upcase
      end
    end

    module Introducer
      def introduce(other)
        "#{name} meets #{other.greet}"
      end
    end
  end

  describe Casting, ".refining" do
    let(:person_class) { Struct.new(:name) }
    let(:amy) { person_class.new("amy") }
    let(:bob) { person_class.new("bob") }

    it "applies roles to the given objects inside the block" do
      result = Casting.refining(amy => RefiningRoles::Greeter) { amy.greet }

      expect(result).must_equal "Hi, amy"
    end

    it "does not apply roles outside the block" do
      Casting.refining(amy => RefiningRoles::Greeter) { amy.greet }

      expect { amy.greet }.must_raise NoMethodError
    end

    it "does not apply roles to other objects of the same class" do
      expect {
        Casting.refining(amy => RefiningRoles::Greeter) { bob.greet }
      }.must_raise NoMethodError
    end

    it "applies different roles to each object" do
      result = Casting.refining(
        amy => RefiningRoles::Greeter,
        bob => [RefiningRoles::Greeter, RefiningRoles::Louder]
      ) { [amy.greet, bob.greet] }

      expect(result).must_equal ["Hi, amy", "Hi, BOB"]
    end

    it "allows roles to call roles assigned after them" do
      result = Casting.refining(
        amy => RefiningRoles::Introducer,
        bob => RefiningRoles::Greeter
      ) { amy.introduce(bob) }

      expect(result).must_equal "amy meets Hi, bob"
    end

    it "applies roles to frozen objects" do
      amy.freeze

      result = Casting.refining(amy => RefiningRoles::Greeter) { amy.greet }

      expect(result).must_equal "Hi, amy"
    end

    # Fails because of https://bugs.ruby-lang.org/issues/22893
    it "restores the outer roles after a nested block" do
      results = []

      Casting.refining(amy => RefiningRoles::Greeter) do
        results << amy.greet
        Casting.refining(amy => [RefiningRoles::Greeter, RefiningRoles::Louder]) do
          results << amy.greet
        end
        results << amy.greet
      end

      expect(results).must_equal ["Hi, amy", "Hi, AMY", "Hi, amy"]
    end
  end
end
