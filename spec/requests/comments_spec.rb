require "rails_helper"

RSpec.describe "Comments", type: :request do
  include ActionView::RecordIdentifier

  let(:user) { create(:user) }
  let(:event) { create(:event) }

  describe "POST /events/:event_id/comments" do
    let(:params) { { comment: { body: "少し遅れます" } } }

    context "ログインしていない場合" do
      it "コメントを記録せず、ログイン画面に移る" do
        expect {
          post event_comments_path(event), params: params
        }.not_to change(Comment, :count)

        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしている場合" do
      before do
        sign_in(user)
      end

      context "コメントを入力した場合" do
        it "自分のコメントとして記録し、出欠の画面の、投稿したコメントの位置に移る" do
          expect {
            post event_comments_path(event), params: params
          }.to change(Comment, :count).by(1)

          expect(response).to redirect_to(edit_event_attendance_path(event, anchor: dom_id(Comment.last)))
          expect(Comment.last).to have_attributes(event: event, member: user.member, body: "少し遅れます")
        end
      end

      context "コメントが空の場合" do
        let(:params) { { comment: { body: "" } } }

        it "コメントを記録せず、出欠の画面の先頭に移ってエラーを伝える" do
          expect {
            post event_comments_path(event), params: params
          }.not_to change(Comment, :count)

          expect(response).to redirect_to(edit_event_attendance_path(event))
          expect(flash[:alert]).to eq("コメントを入力してください")
        end
      end

      context "コメントが空白と改行だけの場合" do
        let(:params) { { comment: { body: " \n　\n" } } }

        it "コメントを記録せず、出欠の画面の先頭に移ってエラーを伝える" do
          expect {
            post event_comments_path(event), params: params
          }.not_to change(Comment, :count)

          expect(response).to redirect_to(edit_event_attendance_path(event))
          expect(flash[:alert]).to eq("コメントを入力してください")
        end
      end
    end
  end
end
