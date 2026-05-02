class CreateAnalysisCaches < ActiveRecord::Migration[7.1]
  def change
    create_table :analysis_caches do |t|
      t.references :report, null: false, foreign_key: true
      t.json :payload, null: false
      t.string :model_version
      t.string :analysis_key
      t.timestamps
    end
    add_index :analysis_caches, :analysis_key
  end
end
