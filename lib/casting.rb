require "casting/version"
require "casting/client"
require "casting/enum"
require "casting/super_delegate"
require "casting/null"
require "casting/context"

module Casting
  class InvalidClientError < StandardError; end

  def self.delegating(assignments)
    assignments.each do |object, mod|
      cast_object(object, mod)
    end
    yield
  ensure
    assignments.each do |object, mod|
      uncast_object(object)
    end
  end

  # Proc#refined was added in Ruby 4.1
  if Proc.method_defined?(:refined)
    # Apply behavior to objects only for the code written inside the block.
    #
    #   Casting.refining(actor => Greeter, other => [Greeter, Louder]) do
    #     actor.greet
    #   end
    #
    # Unlike delegating, the objects do not need to be a Casting::Client, but
    # methods called from the block and defined elsewhere won't see the roles.
    #
    # Roles shared by nested or concurrent blocks may call the wrong method
    # because of https://bugs.ruby-lang.org/issues/22893
    def self.refining(assignments, &block)
      refinements = Module.new do
        # Refine every object before importing so that roles may call each other
        # regardless of the order of the assignments.
        assignments.each_key { |object| refine(object.singleton_class) {} }
        assignments.each do |object, roles|
          refine(object.singleton_class) { import_methods(*roles) }
        end
      end
      block.refined(refinements).call
    end
  end

  def self.cast_object(object, mod)
    raise InvalidClientError.new unless object.respond_to?(:cast_as)

    object.cast_as(mod)
  end

  def self.uncast_object(object)
    return unless object.respond_to?(:uncast)

    object.uncast
  end
end
