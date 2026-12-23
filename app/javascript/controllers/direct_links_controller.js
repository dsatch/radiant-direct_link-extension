// Asks before a breadcrumb in the page editor leaves changes unsaved.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  // unsaved: the form is back from a save that was refused.
  static values = { form: String, unsaved: Boolean, message: String }

  connect() {
    this.form = document.getElementById(this.formValue)
    this.loaded = this.contents()
  }

  check(event) {
    if (!event.target.closest("a")) return
    // These open the link elsewhere, and the editor stays.
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return
    if (this.changed() && !confirm(this.messageValue)) event.preventDefault()
  }

  changed() {
    if (!this.form) return false
    return this.unsavedValue || this.contents() !== this.loaded || this.fieldsChanged() || this.editorsChanged()
  }

  // What saving would send, which has added and removed parts in it too.
  contents() {
    if (!this.form) return ""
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
