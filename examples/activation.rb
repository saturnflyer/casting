# Execute this script with:
#   ruby -I lib examples/activation.rb
#
# A User knows nothing about activation. The Activation context gives the user
# that behavior only when it is needed.

require "casting"

User = Data.define(:name)
class User
  include Casting::Client

  delegate_missing_methods
end

# Remember when each user was activated
ACTIVATIONS = {}

class Activation
  def initialize(user, time = Time.now)
    @user = user.cast_as(Activator)
    @time = time
  end
  attr_reader :user, :time

  def create
    user.create_activation(time)
  end

  def validate
    user.activated?(time)
  end

  module Activator
    def activated?(now = Time.now)
      ACTIVATIONS.key?(self) && ACTIVATIONS[self] <= now
    end

    def create_activation(now = Time.now)
      ACTIVATIONS[self] = now
    end
  end
end

now = Time.now
last_week = now - (7 * 24 * 60 * 60)
user = User.new("Jim")

puts "Activated before create? #{Activation.new(user, now).validate}" # false
Activation.new(user, now).create
puts "Activated now? #{Activation.new(user, now).validate}" # true
puts "Activated last week? #{Activation.new(user, last_week).validate}" # false
