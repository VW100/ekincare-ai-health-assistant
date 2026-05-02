class CreateReports < ActiveRecord::Migration[7.1]
  def change
    create_table :reports do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.date :taken_on, null: false
      t.string :source, default: "mcp"
      t.string :lab_name
      t.json :raw_payload
      t.timestamps
    end
    add_index :reports, [:user_id, :taken_on]
  end
end
