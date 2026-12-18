# A challenge or pool built from a combat-kit role (config/monster_roles.yml),
# with or without a bestiary monster, remembers which, so the GM table can show
# the role's suspense table. Only a link, like monster_key.
class AddRoleKeyToChallengesAndPools < ActiveRecord::Migration[8.2]
  def change
    add_column :challenges, :role_key, :string
    add_column :pools, :role_key, :string
  end
end
