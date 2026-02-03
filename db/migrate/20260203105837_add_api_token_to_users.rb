require "securerandom"

class AddApiTokenToUsers < ActiveRecord::Migration[8.1]
  class User < ApplicationRecord
  end

  def up
    add_column :users, :api_token, :string
    add_index :users, :api_token, unique: true

    User.reset_column_information
    User.find_each do |user|
      user.update_columns(api_token: SecureRandom.hex(20))
    end

    change_column_null :users, :api_token, false
  end

  def down
    remove_index :users, :api_token
    remove_column :users, :api_token
  end
end
