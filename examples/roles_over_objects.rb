# Execute this script with:
#   ruby -I lib examples/roles_over_objects.rb
#
# This code is related to subscription services.
# Instead of making a Subscriber a separate object
# with a reference to a User, make the User play a role.

require "casting"

class User
  include Casting::Client

  delegate_missing_methods
end

# An in-memory stand-in for a database table
class Subscription
  @subscriptions = {}.compare_by_identity

  class << self
    def find_by_subscriber(subscriber)
      @subscriptions[subscriber]
    end

    def create_with_subscriber(subscriber)
      @subscriptions[subscriber] = new
    end
  end
end

module Subscriber
  def subscribe
    @subscription = Subscription.find_by_subscriber(self) || Subscription.create_with_subscriber(self)
    self
  end

  def subscription
    @subscription or raise NoSubscriptionError
  end

  class NoSubscriptionError < StandardError; end
end

# Show the class of the result, or of the error raised
def show(description)
  puts "#{description}: #{yield.class}"
rescue NoMethodError, Subscriber::NoSubscriptionError => error
  puts "#{description}: raised #{error.class}"
end

user = User.new

puts "Without a role"
show("subscription") { user.subscription } # raised NoMethodError
show("subscribe") { user.subscribe } # raised NoMethodError

puts "Cast as a Subscriber"
user.cast_as(Subscriber)
show("subscription") { user.subscription } # raised Subscriber::NoSubscriptionError
show("subscribe") { user.subscribe } # User
show("subscription") { user.subscription } # Subscription

puts "After uncast"
user.uncast
show("subscribe") { user.subscribe } # raised NoMethodError
