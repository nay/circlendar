class User < ApplicationRecord
  has_secure_password validations: false
  has_many :sessions, dependent: :destroy
  has_many :mail_addresses, class_name: "UserMailAddress", dependent: :destroy, autosave: true
  accepts_nested_attributes_for :mail_addresses, allow_destroy: true, reject_if: ->(attrs) { attrs[:address].blank? && attrs[:id].blank? }
  has_one :member, dependent: :destroy, autosave: true

  delegate :name, :name=, :organization_name, :organization_name=,
           :rank, :rank=, :description, :description=, :formatted_rank,
           to: :member, allow_nil: true

  enum :role, { admin: "admin", member: "member" }

  attribute :provisional, :boolean

  validates :password, length: { maximum: 72 }, allow_blank: true
  validates :password, confirmation: true, allow_blank: true
  validates :password, presence: true, unless: -> { provisional? || persisted? }

  scope :active, -> { where(disabled_at: nil) }
  scope :receives_announcements, -> { where(receives_announcements: true) }
  scope :having_email_like, ->(query) {
    where(id: UserMailAddress.where("address LIKE ?", "%#{sanitize_sql_like(query)}%").select(:user_id))
  }
  scope :ordered, -> {
    order(
      Arel.sql("CASE users.role WHEN 'admin' THEN 0 ELSE 1 END"),
      Arel.sql("users.last_accessed_at DESC NULLS LAST"),
      Arel.sql("users.created_at DESC")
    )
  }

  before_validation :mark_blank_mail_addresses_for_destruction
  before_validation :clear_password_digest_if_provisional
  validate :validate_mail_addresses_count
  after_validation :promote_association_errors

  # -- バーチャルアクセサ（mail_addresses.first への委譲） --

  def email_address
    mail_addresses.first&.address
  end

  def email_address=(value)
    if (existing = mail_addresses.first)
      existing.address = value
    else
      mail_addresses.build(address: value)
    end
  end

  def confirmation_token
    mail_addresses.first&.confirmation_token
  end

  def confirmed_at
    mail_addresses.first&.confirmed_at
  end

  def confirmed_at=(value)
    if (existing = mail_addresses.first)
      existing.confirmed_at = value
    else
      mail_addresses.build(confirmed_at: value)
    end
  end

  # -- 状態確認・操作 --

  def confirmed?
    mail_addresses.any?(&:confirmed?)
  end

  def all_mail_addresses_confirmed?
    mail_addresses.all?(&:confirmed?)
  end

  def provisional?
    prov = read_attribute(:provisional)
    prov.nil? ? password_digest.blank? : prov
  end

  def disabled=(value)
    self.disabled_at = (value == "1" || value == true) ? Time.current : nil
  end

  def disabled?
    disabled_at.present?
  end

  def generate_confirmation_token!
    mail_addresses.first&.generate_confirmation_token!
  end

  def confirm!
    mail_addresses.first&.confirm!
  end

  def takeover_signup(mail_address)
    transaction do
      save!
      mail_addresses.where.not(id: mail_address.id).destroy_all
      mail_address.update!(confirmed_at: nil)
    end
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def confirm_new_mail_addresses
    mail_addresses.each do |ma|
      ma.confirmed_at = Time.current if ma.new_record? && !ma.marked_for_destruction?
    end
  end

  private

  def clear_password_digest_if_provisional
    return unless read_attribute(:provisional)
    return if password_digest.blank?

    raise "仮登録状態にできない状態です" unless last_accessed_at.nil? && confirmed?

    self.password_digest = nil
    self.password = nil
    self.password_confirmation = nil
  end

  def mark_blank_mail_addresses_for_destruction
    mail_addresses.each do |ma|
      ma.mark_for_destruction if ma.persisted? && ma.address.blank?
    end
  end

  def validate_mail_addresses_count
    if mail_addresses.reject(&:marked_for_destruction?).empty?
      errors.add(:base, "メールアドレスは1件以上必要です")
    end
  end

  def promote_association_errors
    mail_addresses.each do |ma|
      next if ma.errors.empty?

      ma.errors.where(:address).each do |error|
        if error.type == :taken
          errors.add(:base, "メールアドレス「#{ma.address}」はすでに存在します")
        else
          errors.add(:email_address, error.type, **error.options) unless errors.where(:email_address, error.type).any?
        end
      end
    end

    if member&.errors&.any?
      member.errors.each do |error|
        errors.add(error.attribute, error.type, **error.options) unless errors.where(error.attribute, error.type).any?
      end
    end

    errors.attribute_names.each do |attr|
      errors.delete(attr) if attr.to_s.include?("mail_addresses")
    end
    errors.delete(:member)
  end
end
