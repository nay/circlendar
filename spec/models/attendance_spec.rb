require "rails_helper"

RSpec.describe Attendance, type: :model do
  describe "#after_party_only?" do
    let(:attendance) { build(:attendance, status: status, after_party: after_party) }

    context "練習に不参加と回答している場合" do
      let(:status) { :not_attending }

      context "アフターに参加する場合" do
        let(:after_party) { :attending }

        it "true を返す" do
          expect(attendance).to be_after_party_only
        end
      end

      context "アフターに参加しない場合" do
        let(:after_party) { :not_attending }

        it "false を返す" do
          expect(attendance).not_to be_after_party_only
        end
      end
    end

    context "練習を保留と回答している場合" do
      let(:status) { :undecided }

      context "アフターに参加する場合" do
        let(:after_party) { :attending }

        it "true を返す" do
          expect(attendance).to be_after_party_only
        end
      end
    end

    context "練習に参加と回答している場合" do
      let(:status) { :attending }

      context "アフターに参加する場合" do
        let(:after_party) { :attending }

        it "false を返す" do
          expect(attendance).not_to be_after_party_only
        end
      end
    end
  end
end
