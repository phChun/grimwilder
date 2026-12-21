# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.2].define(version: 2026_12_21_160000) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "adventures", force: :cascade do |t|
    t.integer "identity_id"
    t.integer "campaign_id"
    t.integer "source_adventure_id"
    t.string "source_key"
    t.string "credit"
    t.string "title", null: false
    t.text "summary"
    t.string "pitch"
    t.string "setting"
    t.json "party_is", default: [], null: false
    t.string "party_never"
    t.string "group_arc"
    t.integer "players_min"
    t.integer "players_max"
    t.integer "starting_level"
    t.json "optional_rules", default: [], null: false
    t.json "allowed_paths", default: [], null: false
    t.boolean "pregens_only", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "flow", default: "linear", null: false
    t.index ["campaign_id"], name: "index_adventures_on_campaign_id", unique: true
    t.index ["identity_id"], name: "index_adventures_on_identity_id"
    t.index ["source_adventure_id"], name: "index_adventures_on_source_adventure_id"
  end

  create_table "arcana", force: :cascade do |t|
    t.integer "character_id", null: false
    t.string "name", null: false
    t.string "tier", default: "minor", null: false
    t.string "function", null: false
    t.json "touchstones", default: [], null: false
    t.text "description"
    t.text "limitations"
    t.boolean "expendable", default: false, null: false
    t.boolean "power_pool", default: false, null: false
    t.datetime "used_at"
    t.string "source"
    t.json "rolled_touchstones", default: [], null: false
    t.boolean "lock_ready", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "additions", default: [], null: false
    t.boolean "counted", default: false, null: false
    t.integer "quantity", default: 1, null: false
    t.index ["character_id"], name: "index_arcana_on_character_id"
  end

  create_table "campaign_blocks", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.integer "identity_id", null: false
    t.integer "blocked_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blocked_by_id"], name: "index_campaign_blocks_on_blocked_by_id"
    t.index ["campaign_id", "identity_id"], name: "index_campaign_blocks_on_campaign_id_and_identity_id", unique: true
    t.index ["campaign_id"], name: "index_campaign_blocks_on_campaign_id"
    t.index ["identity_id"], name: "index_campaign_blocks_on_identity_id"
  end

  create_table "campaign_schedules", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.string "cadence"
    t.integer "interval_weeks", default: 1, null: false
    t.integer "weekday", default: 6, null: false
    t.integer "week_of_month"
    t.date "starts_on"
    t.string "start_time", default: "19:00", null: false
    t.string "time_zone", default: "UTC", null: false
    t.boolean "paused", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["campaign_id"], name: "index_campaign_schedules_on_campaign_id", unique: true
  end

  create_table "campaigns", force: :cascade do |t|
    t.string "name", null: false
    t.string "join_code", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "suspense", default: 0, null: false
    t.string "pitch"
    t.string "setting"
    t.json "party_is", default: [], null: false
    t.string "party_never"
    t.string "group_arc"
    t.datetime "archived_at"
    t.json "optional_rules", default: [], null: false
    t.boolean "players_make_characters", default: true, null: false
    t.boolean "players_set_level", default: true, null: false
    t.integer "starting_level"
    t.json "allowed_paths", default: [], null: false
    t.boolean "join_link_enabled", default: true, null: false
    t.boolean "log_talent_uses", default: false, null: false
    t.boolean "gifs", default: true, null: false
    t.index ["archived_at"], name: "index_campaigns_on_archived_at"
    t.index ["join_code"], name: "index_campaigns_on_join_code", unique: true
  end

  create_table "challenges", force: :cascade do |t|
    t.integer "adventure_id", null: false
    t.integer "scene_plan_id"
    t.integer "pool_id"
    t.string "name", null: false
    t.string "kind", default: "task", null: false
    t.integer "size", default: 4, null: false
    t.json "phases", default: [], null: false
    t.boolean "hidden", default: false, null: false
    t.boolean "tick", default: false, null: false
    t.json "traits", default: [], null: false
    t.json "moves", default: [], null: false
    t.string "fail_state"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "monster_key"
    t.string "role_key"
    t.index ["adventure_id"], name: "index_challenges_on_adventure_id"
    t.index ["pool_id"], name: "index_challenges_on_pool_id"
    t.index ["scene_plan_id"], name: "index_challenges_on_scene_plan_id"
  end

  create_table "characters", force: :cascade do |t|
    t.integer "identity_id", null: false
    t.integer "campaign_id"
    t.string "name", null: false
    t.string "path", null: false
    t.integer "level", default: 1, null: false
    t.integer "xp", default: 0, null: false
    t.integer "brawn", default: 1, null: false
    t.integer "agility", default: 1, null: false
    t.integer "wits", default: 1, null: false
    t.integer "presence", default: 1, null: false
    t.integer "spark", default: 0, null: false
    t.integer "thread", default: 2, null: false
    t.boolean "marked_brawn", default: false, null: false
    t.boolean "marked_agility", default: false, null: false
    t.boolean "marked_wits", default: false, null: false
    t.boolean "marked_presence", default: false, null: false
    t.boolean "bloodied", default: false, null: false
    t.boolean "rattled", default: false, null: false
    t.boolean "desperate", default: false, null: false
    t.json "conditions", default: [], null: false
    t.json "backgrounds", default: [], null: false
    t.json "traits", default: [], null: false
    t.string "not_trait"
    t.json "desires", default: [], null: false
    t.string "not_desire"
    t.json "features", default: [], null: false
    t.string "weapons"
    t.json "weapon_styles", default: [], null: false
    t.json "arcs", default: [], null: false
    t.json "bonds", default: [], null: false
    t.text "talents"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "talent_keys", default: [], null: false
    t.json "talent_uses", default: {}, null: false
    t.string "harm_change"
    t.datetime "harm_changed_at"
    t.integer "harm_changed_by_id"
    t.string "status", default: "active", null: false
    t.json "talent_skins", default: {}, null: false
    t.boolean "up_for_grabs", default: false, null: false
    t.json "eldritch_talent_keys", default: [], null: false
    t.datetime "status_changed_at"
    t.string "farewell"
    t.json "talent_choices", default: {}, null: false
    t.json "talent_state", default: {}, null: false
    t.string "stat_progression"
    t.boolean "legacy_core", default: false, null: false
    t.datetime "oathbroken_at"
    t.datetime "oath_redeemed_at"
    t.boolean "level_zero", default: false, null: false
    t.string "armor"
    t.string "vex"
    t.string "vex_subject"
    t.string "prep_note"
    t.integer "prep_thread", default: 0, null: false
    t.datetime "archived_at"
    t.string "path_title"
    t.integer "adventure_id"
    t.text "secret"
    t.json "pool_names", default: {}, null: false
    t.index ["adventure_id"], name: "index_characters_on_adventure_id"
    t.index ["campaign_id"], name: "index_characters_on_campaign_id"
    t.index ["harm_changed_by_id"], name: "index_characters_on_harm_changed_by_id"
    t.index ["identity_id"], name: "index_characters_on_identity_id"
  end

  create_table "game_dates", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.date "occurs_on"
    t.datetime "starts_at"
    t.string "status", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["campaign_id", "occurs_on"], name: "index_game_dates_on_campaign_id_and_occurs_on", unique: true, where: "occurs_on IS NOT NULL"
    t.index ["campaign_id"], name: "index_game_dates_on_campaign_id"
  end

  create_table "identities", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "name"
    t.string "webauthn_user_handle"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "admin", default: false, null: false
    t.datetime "last_signed_in_at"
    t.string "plan", default: "early_access", null: false
    t.string "layout", default: "classic", null: false
    t.string "whats_new_seen"
    t.index ["email_address"], name: "index_identities_on_email_address", unique: true
    t.index ["last_signed_in_at"], name: "index_identities_on_last_signed_in_at"
    t.index ["webauthn_user_handle"], name: "index_identities_on_webauthn_user_handle", unique: true
  end

  create_table "interests", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "role"
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "welcomed_at"
    t.index ["email_address"], name: "index_interests_on_email_address", unique: true
  end

  create_table "items", force: :cascade do |t|
    t.integer "character_id", null: false
    t.string "name", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "quantity", default: 1, null: false
    t.boolean "counted", default: false, null: false
    t.index ["character_id"], name: "index_items_on_character_id"
  end

  create_table "journal_pages", force: :cascade do |t|
    t.integer "membership_id", null: false
    t.text "body", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "title"
    t.boolean "by_gm", default: false, null: false
    t.boolean "locked", default: false, null: false
    t.boolean "favorite", default: false, null: false
    t.integer "character_id"
    t.index ["character_id"], name: "index_journal_pages_on_character_id"
    t.index ["membership_id"], name: "index_journal_pages_on_membership_id"
  end

  create_table "library_reports", force: :cascade do |t|
    t.integer "published_adventure_id", null: false
    t.integer "identity_id"
    t.string "reason", null: false
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["identity_id"], name: "index_library_reports_on_identity_id"
    t.index ["published_adventure_id"], name: "index_library_reports_on_published_adventure_id"
    t.index ["resolved_at"], name: "index_library_reports_on_resolved_at"
  end

  create_table "magic_links", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "code", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_magic_links_on_code", unique: true
    t.index ["expires_at"], name: "index_magic_links_on_expires_at"
  end

  create_table "memberships", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.integer "identity_id", null: false
    t.string "role", default: "player", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "seen_at"
    t.datetime "active_at"
    t.datetime "held_at"
    t.boolean "journal_shared", default: true, null: false
    t.index ["campaign_id", "identity_id"], name: "index_memberships_on_campaign_id_and_identity_id", unique: true
    t.index ["campaign_id"], name: "index_memberships_on_campaign_id"
    t.index ["identity_id"], name: "index_memberships_on_identity_id"
  end

  create_table "messages", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.integer "identity_id"
    t.integer "character_id"
    t.string "name", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "kind", default: "table_talk", null: false
    t.string "speaker_name"
    t.integer "recipient_id"
    t.string "recipient_name"
    t.string "gif_id"
    t.string "gif_title"
    t.string "gif_url"
    t.string "gif_still_url"
    t.integer "gif_width"
    t.integer "gif_height"
    t.index ["campaign_id", "created_at"], name: "index_messages_on_campaign_id_and_created_at"
    t.index ["campaign_id", "kind"], name: "index_messages_on_campaign_id_and_kind"
    t.index ["campaign_id"], name: "index_messages_on_campaign_id"
    t.index ["character_id"], name: "index_messages_on_character_id"
    t.index ["identity_id"], name: "index_messages_on_identity_id"
    t.index ["recipient_id"], name: "index_messages_on_recipient_id"
  end

  create_table "passkeys", force: :cascade do |t|
    t.integer "identity_id", null: false
    t.string "external_id", null: false
    t.text "public_key", null: false
    t.bigint "sign_count", default: 0, null: false
    t.string "name", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_passkeys_on_external_id", unique: true
    t.index ["identity_id"], name: "index_passkeys_on_identity_id"
  end

  create_table "play_session_characters", id: false, force: :cascade do |t|
    t.integer "play_session_id", null: false
    t.integer "character_id", null: false
    t.index ["character_id"], name: "index_play_session_characters_on_character_id"
    t.index ["play_session_id", "character_id"], name: "idx_on_play_session_id_character_id_1d619a4f40", unique: true
  end

  create_table "play_sessions", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.integer "number", null: false
    t.datetime "started_at", null: false
    t.datetime "ended_at"
    t.text "recap"
    t.text "notes"
    t.boolean "standout", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["campaign_id", "number"], name: "index_play_sessions_on_campaign_id_and_number", unique: true
    t.index ["campaign_id"], name: "index_play_sessions_on_campaign_id"
    t.index ["campaign_id"], name: "index_play_sessions_one_open_per_campaign", unique: true, where: "ended_at IS NULL"
  end

  create_table "pools", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.string "name", null: false
    t.string "kind", default: "task", null: false
    t.integer "starting_size", null: false
    t.integer "size", null: false
    t.boolean "hidden", default: false, null: false
    t.json "last_dice", default: [], null: false
    t.integer "last_dropped"
    t.string "last_action"
    t.integer "last_rolled_by_id"
    t.datetime "last_rolled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "phases", default: [], null: false
    t.integer "phase", default: 0, null: false
    t.integer "character_id"
    t.string "refresh"
    t.string "use_key"
    t.integer "arcanum_id"
    t.integer "refills_used", default: 0, null: false
    t.boolean "made_by_talent", default: false, null: false
    t.boolean "tick", default: false, null: false
    t.boolean "goal", default: false, null: false
    t.json "traits", default: [], null: false
    t.json "moves", default: [], null: false
    t.string "fail_state"
    t.string "monster_key"
    t.string "role_key"
    t.index ["arcanum_id"], name: "index_pools_on_arcanum_id", unique: true
    t.index ["campaign_id"], name: "index_pools_on_campaign_id"
    t.index ["character_id", "use_key"], name: "index_pools_on_character_id_and_use_key", unique: true, where: "made_by_talent = 0"
    t.index ["character_id"], name: "index_pools_on_character_id"
    t.index ["last_rolled_by_id"], name: "index_pools_on_last_rolled_by_id"
  end

  create_table "published_adventures", force: :cascade do |t|
    t.integer "identity_id", null: false
    t.integer "adventure_id"
    t.json "data"
    t.json "pending_data"
    t.string "licence", default: "CC BY 4.0", null: false
    t.datetime "submitted_at"
    t.datetime "approved_at"
    t.datetime "hidden_at"
    t.string "review_note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "review_decision"
    t.integer "versions_count", default: 0, null: false
    t.boolean "official", default: false, null: false
    t.string "slug"
    t.index ["adventure_id"], name: "index_published_adventures_on_adventure_id", unique: true
    t.index ["identity_id"], name: "index_published_adventures_on_identity_id"
    t.index ["slug"], name: "index_published_adventures_on_slug", unique: true
  end

  create_table "roll_calls", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.integer "identity_id"
    t.integer "roll_id"
    t.string "kind", null: false
    t.string "status", default: "open", null: false
    t.string "question"
    t.integer "odds", default: 2, null: false
    t.integer "thorns", default: 0, null: false
    t.json "seats", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["campaign_id"], name: "index_roll_calls_on_campaign_id"
    t.index ["campaign_id"], name: "index_roll_calls_one_open_per_campaign", unique: true, where: "status = 'open'"
    t.index ["identity_id"], name: "index_roll_calls_on_identity_id"
    t.index ["roll_id"], name: "index_roll_calls_on_roll_id"
  end

  create_table "rolls", force: :cascade do |t|
    t.integer "campaign_id"
    t.integer "identity_id"
    t.integer "character_id"
    t.integer "pool_id"
    t.string "kind", null: false
    t.string "name", null: false
    t.string "stat"
    t.json "dice", default: [], null: false
    t.json "thorns", default: [], null: false
    t.integer "stat_dice", default: 0, null: false
    t.integer "help_dice", default: 0, null: false
    t.integer "spark_spent", default: 0, null: false
    t.json "damage_reasons", default: [], null: false
    t.string "outcome"
    t.boolean "critical", default: false, null: false
    t.boolean "spark_gained", default: false, null: false
    t.string "pool_action"
    t.integer "dropped"
    t.integer "remaining"
    t.boolean "gm_only", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "question"
    t.json "sides", default: [], null: false
    t.string "winner"
    t.json "assists", default: [], null: false
    t.string "phase"
    t.string "next_phase"
    t.integer "play_session_id"
    t.integer "scene_id"
    t.json "talent_bonuses", default: [], null: false
    t.json "follow_ups", default: [], null: false
    t.json "boosts", default: [], null: false
    t.boolean "refilled", default: false, null: false
    t.string "help_from"
    t.boolean "custom", default: false, null: false
    t.index ["campaign_id", "created_at"], name: "index_rolls_on_campaign_id_and_created_at"
    t.index ["campaign_id"], name: "index_rolls_on_campaign_id"
    t.index ["character_id"], name: "index_rolls_on_character_id"
    t.index ["identity_id"], name: "index_rolls_on_identity_id"
    t.index ["play_session_id"], name: "index_rolls_on_play_session_id"
    t.index ["pool_id"], name: "index_rolls_on_pool_id"
    t.index ["scene_id"], name: "index_rolls_on_scene_id"
  end

  create_table "scene_collections", force: :cascade do |t|
    t.string "title", null: false
    t.text "notes"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "adventure_id", null: false
    t.index ["adventure_id"], name: "index_scene_collections_on_adventure_id"
  end

  create_table "scene_plans", force: :cascade do |t|
    t.string "title", null: false
    t.text "notes"
    t.string "story_question"
    t.integer "position", default: 0, null: false
    t.integer "scene_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "scene_collection_id"
    t.integer "adventure_id", null: false
    t.text "opening"
    t.string "spotlight"
    t.json "crucible_keys", default: [], null: false
    t.json "gm_moves", default: [], null: false
    t.index ["adventure_id"], name: "index_scene_plans_on_adventure_id"
    t.index ["scene_collection_id"], name: "index_scene_plans_on_scene_collection_id"
    t.index ["scene_id"], name: "index_scene_plans_on_scene_id"
  end

  create_table "scenes", force: :cascade do |t|
    t.integer "play_session_id", null: false
    t.integer "campaign_id", null: false
    t.integer "number", null: false
    t.string "title", null: false
    t.text "notes"
    t.datetime "started_at", null: false
    t.datetime "ended_at"
    t.integer "opening_roll_id"
    t.integer "closing_roll_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "story_question"
    t.index ["campaign_id"], name: "index_scenes_on_campaign_id"
    t.index ["closing_roll_id"], name: "index_scenes_on_closing_roll_id"
    t.index ["opening_roll_id"], name: "index_scenes_on_opening_roll_id"
    t.index ["play_session_id", "number"], name: "index_scenes_on_play_session_id_and_number", unique: true
    t.index ["play_session_id"], name: "index_scenes_on_play_session_id"
    t.index ["play_session_id"], name: "index_scenes_one_open_per_session", unique: true, where: "ended_at IS NULL"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "identity_id", null: false
    t.string "ip_address"
    t.string "user_agent", limit: 4096
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["identity_id"], name: "index_sessions_on_identity_id"
  end

  create_table "table_answers", force: :cascade do |t|
    t.integer "table_question_id", null: false
    t.integer "membership_id", null: false
    t.string "name", null: false
    t.string "choice"
    t.text "body"
    t.datetime "answered_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["membership_id"], name: "index_table_answers_on_membership_id"
    t.index ["table_question_id", "membership_id"], name: "index_table_answers_on_table_question_id_and_membership_id", unique: true
    t.index ["table_question_id"], name: "index_table_answers_on_table_question_id"
  end

  create_table "table_questions", force: :cascade do |t|
    t.integer "campaign_id", null: false
    t.integer "identity_id"
    t.text "body"
    t.json "choices", default: [], null: false
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["campaign_id"], name: "index_table_questions_on_campaign_id"
    t.index ["identity_id"], name: "index_table_questions_on_identity_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "adventures", "adventures", column: "source_adventure_id", on_delete: :nullify
  add_foreign_key "adventures", "campaigns"
  add_foreign_key "adventures", "identities"
  add_foreign_key "arcana", "characters", on_delete: :cascade
  add_foreign_key "campaign_blocks", "campaigns", on_delete: :cascade
  add_foreign_key "campaign_blocks", "identities", column: "blocked_by_id", on_delete: :nullify
  add_foreign_key "campaign_blocks", "identities", on_delete: :cascade
  add_foreign_key "campaign_schedules", "campaigns", on_delete: :cascade
  add_foreign_key "challenges", "adventures"
  add_foreign_key "challenges", "pools", on_delete: :nullify
  add_foreign_key "challenges", "scene_plans"
  add_foreign_key "characters", "adventures"
  add_foreign_key "characters", "campaigns"
  add_foreign_key "characters", "identities"
  add_foreign_key "characters", "identities", column: "harm_changed_by_id", on_delete: :nullify
  add_foreign_key "game_dates", "campaigns", on_delete: :cascade
  add_foreign_key "items", "characters"
  add_foreign_key "journal_pages", "characters", on_delete: :cascade
  add_foreign_key "journal_pages", "memberships", on_delete: :cascade
  add_foreign_key "library_reports", "identities", on_delete: :nullify
  add_foreign_key "library_reports", "published_adventures", on_delete: :cascade
  add_foreign_key "memberships", "campaigns"
  add_foreign_key "memberships", "identities"
  add_foreign_key "messages", "campaigns", on_delete: :cascade
  add_foreign_key "messages", "characters", on_delete: :nullify
  add_foreign_key "messages", "identities"
  add_foreign_key "messages", "identities", column: "recipient_id", on_delete: :nullify
  add_foreign_key "passkeys", "identities"
  add_foreign_key "play_session_characters", "characters", on_delete: :cascade
  add_foreign_key "play_session_characters", "play_sessions", on_delete: :cascade
  add_foreign_key "play_sessions", "campaigns"
  add_foreign_key "pools", "arcana", on_delete: :cascade
  add_foreign_key "pools", "campaigns"
  add_foreign_key "pools", "characters", on_delete: :cascade
  add_foreign_key "pools", "identities", column: "last_rolled_by_id"
  add_foreign_key "published_adventures", "adventures", on_delete: :nullify
  add_foreign_key "published_adventures", "identities", on_delete: :cascade
  add_foreign_key "roll_calls", "campaigns"
  add_foreign_key "roll_calls", "identities"
  add_foreign_key "roll_calls", "rolls"
  add_foreign_key "rolls", "campaigns"
  add_foreign_key "rolls", "characters", on_delete: :nullify
  add_foreign_key "rolls", "identities"
  add_foreign_key "rolls", "play_sessions", on_delete: :nullify
  add_foreign_key "rolls", "pools", on_delete: :nullify
  add_foreign_key "rolls", "scenes", on_delete: :nullify
  add_foreign_key "scene_collections", "adventures"
  add_foreign_key "scene_plans", "adventures"
  add_foreign_key "scene_plans", "scene_collections", on_delete: :nullify
  add_foreign_key "scene_plans", "scenes", on_delete: :nullify
  add_foreign_key "scenes", "campaigns"
  add_foreign_key "scenes", "play_sessions", on_delete: :cascade
  add_foreign_key "scenes", "rolls", column: "closing_roll_id", on_delete: :nullify
  add_foreign_key "scenes", "rolls", column: "opening_roll_id", on_delete: :nullify
  add_foreign_key "sessions", "identities"
  add_foreign_key "table_answers", "memberships", on_delete: :cascade
  add_foreign_key "table_answers", "table_questions", on_delete: :cascade
  add_foreign_key "table_questions", "campaigns"
  add_foreign_key "table_questions", "identities"
end
