module Casting
  module SuperDelegate
    # Calls to a role's methods pass through this library, so its own frames
    # sit between super_delegate and the method which called it.
    LIBRARY_PATH = File.join(File.dirname(__FILE__), "")
    NEARBY_FRAMES = 10
    private_constant :LIBRARY_PATH, :NEARBY_FRAMES

    # Call the method of the same name defined in the next delegate stored in your object
    #
    # Because Casting creates an alternative method lookup path using a collection of delegates,
    # you may use `super_delegate` to work like `super`.
    #
    # If you use this feature, be sure that you have created a delegate collection which does
    # have the method you need or you'll see a NoMethodError.
    #
    # Example:
    #
    # module Greeter
    #   def greet
    #     "Hello"
    #   end
    # end
    #
    # module FormalGreeter
    #   include Casting::Super
    #
    #   def greet
    #     "#{super_delegate}, how do you do?"
    #   end
    # end
    #
    # some_object.cast_as(Greeter, FormalGreeter)
    # some_object.greet #=> 'Hello, how do you do?'
    #
    def super_delegate(mod = :none, *args, **kwargs, &block)
      method_name, method_owner = name_and_owner_of_calling_method(caller_locations(1, NEARBY_FRAMES))
      owner = (mod unless mod == :none) || method_delegate(method_name)

      super_delegate_method = unbound_method_from_next_delegate(method_name, owner)
      super_delegate_method.bind_call(self, *args, **kwargs, &block)
    rescue NameError
      # Use the method_owner from the call stack for consistent error messages
      owner_name = method_owner || owner
      raise NoMethodError.new("super_delegate: no delegate method `#{owner_name}##{method_name}' for #{inspect} from ")
    end

    def unbound_method_from_next_delegate(method_name, *skipped)
      method_delegate_skipping(method_name, *skipped).instance_method(method_name)
    end

    def method_delegate_skipping(meth, skipped)
      skipped_index = __delegates__.index(skipped)
      __delegates__[(skipped_index + 1)..__delegates__.length].find { |attendant|
        attendant_methods(attendant).include?(meth)
      }
    end

    # Find the nearest frame outside of this library and Ruby's internals.
    def calling_location(call_stack)
      call_stack.find { |location|
        !location.path.start_with?(LIBRARY_PATH, "<internal:")
      }
    end

    def name_of_calling_method(call_stack)
      method_name, _owner = name_and_owner_of_calling_method(call_stack)
      method_name
    end

    def name_and_owner_of_calling_method(call_stack)
      label = (calling_location(call_stack) || calling_location(caller_locations)).label
      # Ruby 3.4.7+ includes module name in label (e.g., "ModuleName#method_name")
      # Ruby 3.3 and earlier just has method name
      parts = label.split("#")
      if parts.length > 1
        # Ruby 3.4.7+: has owner prefix
        [parts.last.to_sym, parts.first]
      else
        # Ruby 3.3 and earlier: no owner prefix
        [parts.first.to_sym, nil]
      end
    end
  end
end
