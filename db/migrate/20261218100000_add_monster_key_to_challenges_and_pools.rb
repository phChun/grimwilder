# A planned challenge or a pool made from a bestiary monster (config/monsters.yml)
# remembers which, so the GM table can show its goals, senses and role. Only a
# link: the challenge's own traits and moves stay the source of truth.
class AddMonsterKeyToChallengesAndPools < ActiveRecord::Migration[8.2]
  def change
    add_column :challenges, :monster_key, :string
    add_column :pools, :monster_key, :string
  end
end
