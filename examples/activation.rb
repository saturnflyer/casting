# Execute this script with:
#   ruby -I lib examples/activation.rb
#
# A User knows nothing about activation. The Activation context gives the user
# that behavior only when it is needed.

require "casting"

User = Data.define(:id)
class User
  include Casting::Client

  delegate_missing_methods
end

# An in-memory stand-in for a database table
class ActivationRecord
  class Invalid < StandardError; end

  @records = {}

  class << self
    def find_by_user_id(user_id)
      @records[user_id]
    end

    def create!(user, created_at)
      raise Invalid, "user must have an id" unless user.id

      @records[user.id] = new(created_at)
    end
  end

  def initialize(created_at)
    @created_at = created_at
  end
  attr_reader :created_at

  def active_at?(time)
    created_at <= time
  end
end

module NullActivationRecord
  def self.active_at?(_time)
    false
  end
end

class Activation
  def initialize(user, time = Time.now)
    @user = user.cast_as(Activator)
    @time = time
  end
  attr_reader :user, :time

  def create
    user.create_activation(time)
  end

  def valid?
    user.activated?(time)
  end

  module Activator
    def activated?(now = Time.now)
      activation = ActivationRecord.find_by_user_id(id) || NullActivationRecord
      activation.active_at?(now)
    end

    def create_activation(now = Time.now)
      ActivationRecord.create!(self, now)
    rescue ActivationRecord::Invalid => error
      puts "Could not activate: #{error.message}"
    end
  end
end

now = Time.now
last_week = now - (7 * 24 * 60 * 60)
user = User.new(1)

puts "Activated before create? #{Activation.new(user, now).valid?}" # false
Activation.new(user, now).create
puts "Activated now? #{Activation.new(user, now).valid?}" # true
puts "Activated last week? #{Activation.new(user, last_week).valid?}" # false

Activation.new(User.new(nil)).create # Could not activate: user must have an id
