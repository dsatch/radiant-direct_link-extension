// Asks before the page editor is left with changes unsaved: by a link, the
// browser's Back and Forward buttons, or closing or reloading the tab. The
// form's own Cancel link doesn't ask.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  // unsaved: the form is back from a save that was refused.
  static values = { form: String, unsaved: Boolean, message: String }

  connect() {
    this.form = document.getElementById(this.formValue)
    if (!this.form) return
    this.loaded = this.contents()
    this.notePlace()
    this.listening = new AbortController()
    const { signal } = this.listening
    // Links' own scripts, such as the editor's tabs, run before this, and
    // Turbo, which opens the rest, after it.
    document.addEventListener("click", (event) => this.clicked(event), { signal })
    document.addEventListener("turbo:load", () => this.notePlace(), { signal })
    window.addEventListener("popstate", (event) => this.movedInHistory(event), { signal })
    this.putTurboLast()
    window.addEventListener("beforeunload", (event) => this.unloading(event), { signal })
    this.form.addEventListener("submit", () => { this.saving = true }, { signal })
    // A redirect means it was saved, whatever the next page's answer: Radiant
    // gives Turbo a 406 there, and Turbo then reloads.
    this.form.addEventListener("turbo:submit-end", ({ detail }) => {
      this.saving = detail.success || !!detail.fetchResponse?.redirected
    }, { signal })
  }

  disconnect() {
    this.listening?.abort()
  }

  clicked(event) {
    const link = event.target.closest?.("a[href]")
    if (!link || event.defaultPrevented || event.target.isContentEditable || !this.leavesEditor(link, event)) return
    if (!this.isCancel(link) && !this.mayLeave()) return event.preventDefault()
    this.leave()
  }

  // Not one that opens elsewhere, or a place on this page.
  leavesEditor(link, event) {
    if (event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return false
    if ((link.target && link.target !== "_self") || link.hasAttribute("download")) return false
    if (!/^https?:$/.test(link.protocol)) return false
    return !(link.hash && link.href.split("#")[0] === location.href.split("#")[0])
  }

  isCancel(link) {
    return this.form.contains(link) && !!link.closest(".buttons")
  }

  // Turbo changes the page itself here, so the browser doesn't ask. The move
  // is already made: staying means going back to where the editor was.
  movedInHistory(event) {
    if (this.returning) {
      this.returning = false
      return event.stopImmediatePropagation()
    }
    const place = event.state?.turbo?.restorationIndex
    if (place === undefined || this.place === undefined || place === this.place) return
    if (this.mayLeave()) return this.leave()
    event.stopImmediatePropagation()
    this.returning = true
    history.go(this.place - place)
  }

  // The window's listeners run in the order they were added, and Turbo's was
  // first: it would change the page before this could ask.
  putTurboLast() {
    const listener = window.Turbo?.navigator?.history?.onPopState
    if (!listener) return
    window.removeEventListener("popstate", listener)
    window.addEventListener("popstate", listener)
  }

  notePlace() {
    this.place = history.state?.turbo?.restorationIndex
  }

  // The browser asks, in its own words.
  unloading(event) {
    if (!this.saving && !this.leaving && this.changed()) event.preventDefault()
  }

  mayLeave() {
    return !this.changed() || confirm(this.messageValue)
  }

  // So the browser doesn't ask as well. Only for now, in case the link
  // turns out not to leave, such as one to a file.
  leave() {
    this.leaving = true
    setTimeout(() => { this.leaving = false }, 1000)
  }

  changed() {
    return this.unsavedValue || this.contents() !== this.loaded || this.fieldsChanged() || this.editorsChanged()
  }

  // What saving would send, which has added and removed parts in it too.
  contents() {
    return JSON.stringify([...new FormData(this.form)].map(([name, value]) => [name, value instanceof File ? value.name : value]))
  }

  // Against what the server sent: with the browser's Back button, the form
  // can already have changes in it when this starts.
  fieldsChanged() {
    const lines = (text) => text.replace(/\r\n?/g, "\n")
    return [...this.form.elements].some((field) => {
      if (!field.name || field.disabled) return false
      if (field.type === "checkbox" || field.type === "radio") return field.checked !== field.defaultChecked
      if (field instanceof HTMLSelectElement) {
        const options = [...field.options]
        return options.some((option) => option.defaultSelected) && options.some((option) => option.selected !== option.defaultSelected)
      }
      if (field instanceof HTMLTextAreaElement || field instanceof HTMLInputElement) {
        return field.type !== "hidden" && field.type !== "file" && lines(field.value) !== lines(field.defaultValue)
      }
      return false
    })
  }

  // CKEditor's text goes into the form only when it's saved, so the CKEditor
  // extension's controllers are asked.
  editorsChanged() {
    return [...this.form.querySelectorAll('[data-controller~="ck-editor"]')].some((element) =>
      this.application.getControllerForElementAndIdentifier(element, "ck-editor")?.changed)
  }
}
