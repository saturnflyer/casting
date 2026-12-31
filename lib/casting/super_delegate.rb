module Casting
  module SuperDelegate
    # Calls to a role's methods pass through this library, so its own frames
    # sit between super_delegate and the method which called it.
    LIBRARY_PATH = File.join(File.dirname(__FILE__), "")
    NEARBY_FRAMES = 10
    private_constant :LIBRARY_PATH, :NEARBY_FRAMES

    # These are called on SuperDelegate itself because a client does not include
    # this module. Calling them on the client would send each one through
    # method_missing and a new delegation.
    class << self
      # The name and owner of the nearest method outside of this library and
      # Ruby's internals, or nil when the given frames do not include one.
      def calling_method(call_stack)
        location = call_stack.find { |frame|
          !frame.path.start_with?(LIBRARY_PATH, "<internal:")
        }
        return unless location

        # Ruby 3.4+ includes the owner in the label (e.g., "ModuleName#method_name")
        # Ruby 3.3 and earlier only has the method name
        parts = location.label.split("#")
        [parts.last.to_sym, (parts.first if parts.length > 1)]
      end

      # Null and Blank claim any method in method_defined? without defining it,
      # so ask about each visibility instead.
      def defines_method?(attendant, name)
        if Module === attendant
          attendant.public_method_defined?(name) ||
            attendant.protected_method_defined?(name) ||
            attendant.private_method_defined?(name)
        else
          attendant.methods.include?(name) || attendant.private_methods.include?(name)
        end
      end
    end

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
      method_name, method_owner = SuperDelegate.calling_method(caller_locations(1, NEARBY_FRAMES)) ||
        SuperDelegate.calling_method(caller_locations(1))
      owner = (mod unless mod == :none) || method_delegate(method_name)

      delegates = __delegates__
      next_delegate = delegates.drop(delegates.index(owner) + 1).find { |attendant|
        SuperDelegate.defines_method?(attendant, method_name)
      }
      next_delegate.instance_method(method_name).bind_call(self, *args, **kwargs, &block)
    rescue NameError
      # Use the method_owner from the call stack for consistent error messages
      owner_name = method_owner || owner
      raise NoMethodError.new("super_delegate: no delegate method `#{owner_name}##{method_name}' for #{inspect} from ")
    end
  end
end
