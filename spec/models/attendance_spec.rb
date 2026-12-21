require "rails_helper"

RSpec.describe Attendance, type: :model do
  describe "#after_party_only?" do
    context "練習に参加しない場合" do
      context "アフターに参加する場合" do
        it "練習が不参加でも保留でも、true を返す" do
          expect(build(:attendance, status: :not_attending, after_party: :attending)).to be_after_party_only
          expect(build(:attendance, status: :undecided, after_party: :attending)).to be_after_party_only
        end
      end

      context "アフターに参加しない場合" do
        it "false を返す" do
          expect(build(:attendance, status: :not_attending, after_party: :not_attending)).not_to be_after_party_only
        end
      end
    end

    context "練習に参加する場合" do
      it "アフターに参加しても、false を返す" do
        expect(build(:attendance, status: :attending, after_party: :attending)).not_to be_after_party_only
      end
    end
  end
end
