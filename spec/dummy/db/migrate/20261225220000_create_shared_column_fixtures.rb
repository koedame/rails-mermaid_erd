class CreateSharedColumnFixtures < ActiveRecord::Migration[5.2]
  def change
    create_table :reviews do |t|
      t.string :type
      t.bigint :approver_id
      t.bigint :rejecter_id
      t.bigint :requester_id
    end

    create_table :attendances do |t|
      t.string :organization_code, null: false
      t.string :member_code, null: false
    end
  end
end
