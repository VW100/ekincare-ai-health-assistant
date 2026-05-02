class CreateObservations < ActiveRecord::Migration[7.1]
  def change
    create_table :observations do |t|
      t.references :report, null: false, foreign_key: true
      t.string :marker, null: false
      t.string :display_name, null: false
      t.string :loinc
      t.decimal :value, precision: 12, scale: 4, null: false
      t.string :unit, null: false
      t.decimal :reference_low, precision: 12, scale: 4
      t.decimal :reference_high, precision: 12, scale: 4
      t.string :status
      t.date :taken_on
      t.timestamps
    end
    add_index :observations, [:report_id, :marker]
    add_index :observations, :marker
  end
end
