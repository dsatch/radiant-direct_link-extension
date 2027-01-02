# Page Finder

Finds pages in the admin of [Radiant CMS](https://github.com/radiant/radiant), and
links them to the site and to the pages above them. It was called Direct Link, and
the gem still is. This is
[radiant-direct_link-extension](https://github.com/gunn/radiant-direct_link-extension)
for Radiant on Rails 8, as the gem `radiant_direct_link`. The old code is in
`legacy/`.

    gem "radiant_direct_link", github: "dsatch/radiant-direct_link-extension", branch: "rails8"

## Finding a page

Above the page list is a box, **Find a page**. It takes:

* part of a title or address, in any order: `carpa trial` finds "Trials of
  macrocarpa". Capitals and accents make no difference, so `totara` finds "Tōtara"
* a page's id
* an address copied from the browser

The best match comes first, and drafts and hidden pages are found too. Each result
opens the page's editor, and its status links to the page on the site. Up to 50
pages are shown.

**Look in the pages' text as well**, below the results, searches all the parts of
every page, Radius tags included. It uses the saved pages, with nothing to set up.

With the page permissions extension, somebody kept to their groups' pages sees the
titles of the others, as in the page list, but can't open them from here, and isn't
told what's in their text.

The [CKEditor extension](https://github.com/dsatch/radiant-ck_editor_filter-extension)
uses the same search for its link button. It's at `/admin/pages/find.json?q=`.

## Links and breadcrumbs

At the top of the page editor, two rows of breadcrumbs, from the home page down
to the page itself. The first has their ids, and links to their editors. Below each id
is the page's title, which links to the page on the site:

    Admin: 1    >> 12       >> 34
    Site:  Home >> About us >> Contact

Right click an id and choose **Copy** in the browser's menu to copy it. Pointing at
one shows the page's title.

The heading has the page's id, as in "Edit Page 1234". Clicking the id copies it,
to use in a tag such as `<r:find id="1234">` or a setting.

In the page tree, each page's status links to the page on the site.

With the page permissions extension
(`radiant_page_reader_group_permissions`), a page the user can't edit is in the
first row as plain text.

## Pages that aren't published

These link to the site's dev address, where Radiant shows pages whatever their
status. That's the setting `dev.host`. Without it they're plain text, unless the
admin itself is being used at an address starting with `dev.`.

## Changes from the old extension

* The editor has the breadcrumbs in place of the page's status as a link.
* The page's id in the editor's heading is new.
* Finding a page is new.
* Without `dev.host`, unpublished pages aren't links. They were links to an address
  guessed from the site's, whether or not there was one.
* Links to the dev address keep to https when the admin uses it.

## Tests

    bundle install
    bundle exec rake

To run them on MySQL, name an empty database:

    TEST_DATABASE_URL="trilogy://root@127.0.0.1/finder_test?encoding=utf8mb4" bundle exec rake

## Acknowledgements

Arthur Gunn wrote the original, with work by udzura. Rails 8 version by Dean Satchell.
