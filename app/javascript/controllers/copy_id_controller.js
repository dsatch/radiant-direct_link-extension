import { Controller } from "@hotwired/stimulus"

// The page's id in the editor's heading: a click puts it on the clipboard.
export default class extends Controller {
  static targets = ["id", "status"]

  disconnect() {
    clearTimeout(this.timer)
    this.statusTarget.textContent = ""
  }

  async copy() {
    const { copied, failed } = this.statusTarget.dataset
    this.statusTarget.textContent = (await this.write(this.idTarget.textContent.trim())) ? copied : failed
    clearTimeout(this.timer)
    this.timer = setTimeout(() => { this.statusTarget.textContent = "" }, 2000)
  }

  // Browsers only allow the clipboard at https addresses, and localhost.
  // Elsewhere, copying a selection still works. If neither does, the id is
  // left selected, to copy by hand.
  async write(text) {
    try {
      await navigator.clipboard.writeText(text)
      return true
    } catch {
      const selection = getSelection()
      selection.selectAllChildren(this.idTarget)
      const copied = document.execCommand("copy")
      if (copied) selection.removeAllRanges()
      return copied
    }
  }
}
