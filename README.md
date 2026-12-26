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

The heading has the page's id, as in "Edit Page 1234". Clicking the id copies it,
to use in a tag such as `<r:find id="1234">` or a setting.

In the page tree, each page's status links to the page on the site.

With the page permissions extension
(`radiant_page_reader_group_permissions`), a page the user can't edit is in the
second row as plain text.

## Pages that aren't published

These link to the site's dev address, where Radiant shows pages whatever their
status. That's the setting `dev.host`. Without it they're plain text, unless the
admin itself is being used at an address starting with `dev.`.

## Changes from the old extension

* The editor has the breadcrumbs in place of the page's status as a link.
* The page's id in the editor's heading is new.
* Without `dev.host`, unpublished pages aren't links. They were links to an address
  guessed from the site's, whether or not there was one.
* Links to the dev address keep to https when the admin uses it.

## Tests

    bundle install
    bundle exec rake

## Acknowledgements

Arthur Gunn wrote the original, with work by udzura. Rails 8 version by Dean Satchell.
