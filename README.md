# Direct Link

Links from the page admin of [Radiant CMS](https://github.com/radiant/radiant) to
the pages on the site. This is
[radiant-direct_link-extension](https://github.com/gunn/radiant-direct_link-extension)
for Radiant on Rails 8, as the gem `radiant_direct_link`. The old code is in
`legacy/`.

    gem "radiant_direct_link", github: "dsatch/radiant-direct_link-extension", branch: "rails8"

## What it adds

At the top of the page editor, two rows of breadcrumbs, from the home page down
to the page itself. The first links to the pages on the site, the second to
their editors:

    Site:  Home >> About us >> Contact
    Admin: Home >> About us >> Contact

The editor asks before it's left with unsaved changes, the CKEditor extension's
included: by any link, the browser's Back and Forward buttons, or closing or
reloading the tab, when the browser asks in its own words. The form's Cancel link
doesn't ask, and nor does opening a link in another tab.

In the page tree, each page's status links to the page on the site.

With the page permissions extension
(`radiant_page_reader_group_permissions`), a page the user can't edit is in the
second row as plain text.

## Pages that aren't published

These link to the site's dev address, where Radiant shows pages whatever their
status. It's the setting `dev.host` or, without one, `dev.` and the admin's own
host name. That address has to lead to the site for the links to work.

## Changes from the old extension

* The editor has the breadcrumbs in place of the page's status as a link.
* Without `dev.host`, the dev address of `www.example.org.nz` is
  `dev.example.org.nz`. It was `dev.org.nz`.
* Links to the dev address keep to https when the admin uses it.

## Tests

    bundle install
    bundle exec rake
