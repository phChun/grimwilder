namespace :library do
  desc "Bring Grimwilder's own adventures (config/adventures/*.yml) into an admin's adventures, listed as official: bin/rails \"library:import[admin@example.com]\""
  task :import, [ :email ] => :environment do |_task, args|
    admin = Identity.find_by!(email_address: args.fetch(:email))
    imported = Adventure::Official.import!(by: admin)
    puts imported.any? ? "Imported #{imported.map(&:key).to_sentence}." : "Nothing to import: they're all in the library."
  end
end
