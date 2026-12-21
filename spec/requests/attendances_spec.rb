require "rails_helper"

RSpec.describe "Attendances", type: :request do
  include ActionView::RecordIdentifier

  let(:user) { create(:user) }
  let(:event) { create(:event) }

  describe "GET /events/:event_id/attendance/edit" do
    context "ログインしていない場合" do
      it "ログイン画面に移る" do
        get edit_event_attendance_path(event)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしている場合" do
      before do
        sign_in(user)
      end

      context "ほかのメンバーが参加と回答している場合" do
        before do
          create(:attendance, event: event, status: :attending, player: create(:member, name: "参加するメンバー"))
        end

        it "出欠の画面に、参加者を表示する" do
          get edit_event_attendance_path(event)

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("参加するメンバー")
        end
      end

      context "コメントが投稿されている場合" do
        context "投稿日時の古いコメントが、あとから記録されている場合" do
          before do
            create(:comment, event: event, body: "後のコメント", created_at: 1.hour.ago)
            create(:comment, event: event, body: "先のコメント", created_at: 2.hours.ago)
          end

          it "コメントを古い順に表示する" do
            get edit_event_attendance_path(event)

            expect(response.body.index("先のコメント")).to be < response.body.index("後のコメント")
          end
        end

        context "不参加と回答してコメントを書き、そのあとで練習とアフターに参加すると回答し直した人のコメントがある場合" do
          let(:changed_member) { create(:member, name: "回答し直した人") }
          let(:comment) { create(:comment, event: event, member: changed_member) }

          before do
            attendance = create(:attendance, event: event, player: changed_member, status: :not_attending, after_party: :not_attending)
            comment
            attendance.update!(status: :attending, after_party: :attending)
          end

          it "名前の横に、コメントを書いたときではなく、いまの参加状況を表示する" do
            get edit_event_attendance_path(event)

            page = Capybara.string(response.body)
            expect(page.find("##{dom_id(comment)}")).to have_text("回答し直した人 参加🍺", normalize_ws: true)
          end
        end

        context "練習には参加せず、アフターにだけ参加する人のコメントがある場合" do
          let(:after_party_only_member) { create(:member, name: "アフターだけ来る人") }
          let!(:comment) { create(:comment, event: event, member: after_party_only_member) }

          before do
            create(:attendance, event: event, player: after_party_only_member, status: :not_attending, after_party: :attending)
          end

          it "名前の横に「アフターのみ」と表示する" do
            get edit_event_attendance_path(event)

            page = Capybara.string(response.body)
            expect(page.find("##{dom_id(comment)}")).to have_text("アフターだけ来る人 アフターのみ🍺", normalize_ws: true)
          end
        end

        context "画面を見ている本人と、ほかの会員が、どちらもまだ回答せずにコメントを書いている場合" do
          let!(:own_comment) { create(:comment, event: event, member: user.member) }
          let!(:other_comment) { create(:comment, event: event, member: create(:member, name: "まだ回答していない人")) }

          it "どちらのコメントにも、名前の横に「未回答」と表示する" do
            get edit_event_attendance_path(event)

            page = Capybara.string(response.body)
            expect(page.find("##{dom_id(own_comment)}")).to have_text("#{user.member.name} 未回答", normalize_ws: true)
            expect(page.find("##{dom_id(other_comment)}")).to have_text("まだ回答していない人 未回答", normalize_ws: true)
          end
        end
      end
    end
  end

  describe "PATCH /events/:event_id/attendance" do
    let(:params) { { attendance: { status: "attending", after_party: "not_attending", message: "遅れて参加します" } } }

    context "ログインしていない場合" do
      it "出欠を記録せず、ログイン画面に移る" do
        expect {
          patch event_attendance_path(event), params: params
        }.not_to change(Attendance, :count)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしている場合" do
      before do
        sign_in(user)
      end

      context "まだ回答していない場合" do
        it "出欠を記録し、ダッシュボードに移る" do
          expect {
            patch event_attendance_path(event), params: params
          }.to change(Attendance, :count).by(1)

          expect(response).to redirect_to(root_path)
          expect(Attendance.last).to have_attributes(
            event: event, player: user.member, status: "attending", after_party: "not_attending", message: "遅れて参加します"
          )
        end
      end

      context "すでに回答している場合" do
        let!(:attendance) { create(:attendance, event: event, player: user.member, status: :not_attending) }

        it "記録済みの出欠を書き換え、ダッシュボードに移る" do
          expect {
            patch event_attendance_path(event), params: params
          }.not_to change(Attendance, :count)

          expect(response).to redirect_to(root_path)
          expect(attendance.reload).to have_attributes(status: "attending", after_party: "not_attending", message: "遅れて参加します")
        end
      end
    end
  end
end
