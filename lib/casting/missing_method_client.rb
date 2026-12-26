require "casting/method_consolidator"

module Casting
  module MissingMethodClient
    NO_DELEGATES = [].freeze
    private_constant :NO_DELEGATES

    def cast_as(*attendants)
      attendants.each do |attendant|
        validate_attendant(attendant)
        attendant.cast_object(self) if attendant.respond_to?(:cast_object)
        __add_delegate__(attendant)
      end
      self
    end

    def uncast(count = 1)
      count.times do
        attendant = __remove_delegate__
        attendant.uncast_object(self) if attendant.respond_to?(:uncast_object)
      end
      self
    end

    def delegated_methods(all = true)
      __delegates__.flat_map { |attendant|
        attendant_methods(attendant, all)
      }
    end

    def delegated_public_methods(include_super = true)
      __delegates__.flat_map { |attendant|
        attendant_public_methods(attendant, include_super)
      }
    end

    def delegated_protected_methods(include_super = true)
      __delegates__.flat_map { |attendant|
        attendant_protected_methods(attendant, include_super)
      }
    end

    def delegated_private_methods(include_super = true)
      __delegates__.flat_map { |attendant|
        attendant_private_methods(attendant, include_super)
      }
    end

    private

    # Reading must not store anything, otherwise every object asked about a
    # missing method would leave an entry behind.
    def __delegates__
      Thread.current[:instance_delegates]&.[](object_id) || NO_DELEGATES
    end

    def __add_delegate__(attendant)
      store = Thread.current[:instance_delegates] ||= {}
      (store[object_id] ||= []).unshift(attendant)
    end

    def __remove_delegate__
      delegates = __delegates__
      return if delegates.empty?

      attendant = delegates.shift
      Thread.current[:instance_delegates].delete(object_id) if delegates.empty?
      attendant
    end

    def method_missing(meth, ...)
      attendant = method_delegate(meth)
      if attendant
        cast(meth, attendant, ...)
      else
        super
      end
    end

    def respond_to_missing?(meth, *)
      method_delegate(meth) ? true : super
    end

    def method_delegate(meth)
      __delegates__.find { |attendant|
        if Module === attendant
          attendant.method_defined?(meth) || attendant.private_method_defined?(meth)
        else
          attendant.respond_to?(:method_defined?) && attendant.method_defined?(meth) ||
            attendant_methods(attendant).include?(meth)
        end
      }
    end

    def attendant_methods(attendant, all = true)
      collection = attendant_public_methods(attendant) + attendant_protected_methods(attendant)
      collection += attendant_private_methods(attendant) if all
      collection
    end

    def attendant_public_methods(attendant, include_super = true)
      if Module === attendant
        attendant.public_instance_methods(include_super)
      else
        attendant.public_methods(include_super)
      end
    end

    def attendant_protected_methods(attendant, include_super = true)
      if Module === attendant
        attendant.protected_instance_methods(include_super)
      else
        attendant.protected_methods(include_super)
      end
    end

    def attendant_private_methods(attendant, include_super = true)
      if Module === attendant
        attendant.private_instance_methods(include_super)
      else
        attendant.private_methods(include_super)
      end
    end
  end
end
