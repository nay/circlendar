import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="submit-once"
// Turbo を使わずに送るフォームで、送信中に送信ボタンをもう一度押せないようにする
export default class extends Controller {
  connect() {
    this.enable = this.enable.bind(this)
    window.addEventListener("pageshow", this.enable) // ブラウザの「戻る」でそのまま表示し直されたページでも、ボタンを押せるように戻す
  }

  disconnect() {
    window.removeEventListener("pageshow", this.enable)
  }

  disable() {
    this.submitButtons.forEach((button) => { button.disabled = true })
  }

  enable() {
    this.submitButtons.forEach((button) => { button.disabled = false })
  }

  get submitButtons() {
    return this.element.querySelectorAll('[type="submit"]')
  }
}
