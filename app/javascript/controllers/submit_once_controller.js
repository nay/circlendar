import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="submit-once"
// Turbo を使わずに送るフォームで、送信中に送信ボタンをもう一度押せないようにする
export default class extends Controller {
  connect() {
    this.enable() // Turbo が取っておいた画面から表示し直したときも、ボタンを押せるように戻す
    this.enable = this.enable.bind(this)
    window.addEventListener("pageshow", this.enable) // ブラウザのキャッシュ（bfcache）から表示し直したときは connect が呼ばれないので、ここで戻す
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
