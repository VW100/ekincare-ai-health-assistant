class AddUniqueIndexToAnalysisCaches < ActiveRecord::Migration[7.1]
  def change
    remove_index :analysis_caches, :analysis_key, if_exists: true
    add_index :analysis_caches, :analysis_key, unique: true
  end
end
