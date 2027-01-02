import { Controller } from "@hotwired/stimulus"

// The page ids in the editor's breadcrumbs: a right click selects the id, so
// that Copy in the browser's own menu copies it. Without this the menu only
// has the link's address. The rest of the menu, and a left click, are as usual.
export default class extends Controller {
  select({ currentTarget }) {
    getSelection().selectAllChildren(currentTarget)
  }
}
