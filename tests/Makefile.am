LIBS =

check_PROGRAMS = simple-pie simple simple-execstack main main-no-pie main-no-pie-rpath main-emit-relocs pad-to-page too-many-strtab main-scoped big-dynstr no-rpath contiguous-note-sections large-page

no_rpath_arch_TESTS = \
  no-rpath-alpha.sh \
  no-rpath-amd64.sh \
  no-rpath-armel.sh \
  no-rpath-armhf.sh \
  no-rpath-hurd-i386.sh \
  no-rpath-i386.sh \
  no-rpath-ia64.sh \
  no-rpath-kfreebsd-amd64.sh \
  no-rpath-kfreebsd-i386.sh \
  no-rpath-mips.sh \
  no-rpath-mipsel.sh \
  no-rpath-powerpc.sh \
  no-rpath-s390.sh \
  no-rpath-sh4.sh \
  no-rpath-sparc.sh

src_TESTS = \
  plain-fail.sh plain-run.sh shrink-rpath.sh set-interpreter-short.sh \
  set-interpreter-long.sh set-rpath.sh add-rpath.sh no-rpath.sh big-dynstr.sh \
  set-rpath-library.sh soname.sh shrink-rpath-with-allowed-prefixes.sh \
  set-rpath-rel-map.sh \
  remove-rld-map-rel.sh \
  force-rpath.sh \
  plain-needed.sh \
  output-flag.sh \
  too-many-strtab.sh \
  no-rpath-pie-powerpc.sh \
  build-id.sh \
  invalid-elf.sh \
  endianness.sh \
  crel-sh-info.sh \
  section-info.sh \
  contiguous-note-sections.sh \
  no-gnu-hash.sh \
  change-abi.sh \
  grow-file.sh \
  executable-page-growth.sh \
  executable-header-rewrite.sh \
  header-load-pht-growth.sh \
  strip-gap-rewrite.sh \
  no-dynamic-section.sh \
  args-from-file.sh \
  basic-flags.sh \
  set-empty-rpath.sh \
  phdr-corruption.sh \
  pht-collision.sh \
  preserve-init.sh \
  replace-needed.sh \
  replace-add-needed.sh \
  add-debug-tag.sh \
  build-resolution-cache.sh \
  build-resolution-cache-stale.sh \
  build-resolution-cache-edits.sh \
  build-resolution-cache-no-pie.sh \
  build-resolution-cache-symtab.sh \
  build-resolution-cache-search-hint.sh \
  repeated-updates.sh \
  empty-note.sh \
  print-execstack.sh \
  modify-execstack.sh \
  rename-dynamic-symbols.sh \
  overlapping-segments-after-rounding.sh \
  shared-rpath.sh \
  short-first-segment.sh \
  empty-note.sh \
  set-interpreter-same.sh \
  property-rewrite.sh \
  verdef-relocate.sh \
  large-page-dynamic.sh \
  zsh-completion.sh

build_TESTS = \
  $(no_rpath_arch_TESTS)

TESTS = $(src_TESTS) $(build_TESTS)

EXTRA_DIST = no-rpath-prebuild $(src_TESTS) no-rpath-prebuild.sh invalid-elf endianness empty-note \
			 overlapping-segments-after-rounding short-first-segment.gz

TESTS_ENVIRONMENT = PATCHELF_DEBUG=1 STRIP=$(STRIP) NM=$(NM) OBJDUMP=$(OBJDUMP) READELF=$(READELF) OBJCOPY=$(OBJCOPY) STRINGS=$(STRINGS)

$(no_rpath_arch_TESTS): no-rpath-prebuild.sh
	@ln -s $< $@

CLEANFILES = big-dynstr.c many-syms.c many-syms-main.c
clean-local:
	$(RM) -r scratch $(no_rpath_arch_TESTS)

# by default, use -fpic to compile
AM_CFLAGS = -fpic
LDFLAGS_local = -Wl,--disable-new-dtags -Wl,-rpath-link=. -L. $(AM_LDFLAGS)
LDFLAGS_sharedlib = -Wl,--disable-new-dtags -shared -L. $(AM_LDFLAGS)
export NIX_DONT_SET_RPATH=1
export NIX_LDFLAGS=

simple_SOURCES = simple.c
# no -fpic for simple.o
simple_CFLAGS =
simple_LDFLAGS = -Wl,-z,noexecstack

simple_pie_SOURCES = simple.c
simple_pie_CFLAGS = -fPIC -pie

simple_execstack_SOURCES = simple.c
simple_execstack_CFLAGS =
simple_execstack_LDFLAGS = -Wl,-z,execstack

main_SOURCES = main.c
main_LDADD = -lfoo $(AM_LDADD)
main_DEPENDENCIES = libfoo.so
main_LDFLAGS = $(LDFLAGS_local)

# Non-PIE (ET_EXEC) variant of main, to exercise rewriteSectionsExecutable().
main_no_pie_SOURCES = main.c
main_no_pie_CFLAGS = -fno-pie
main_no_pie_LDADD = -lfoo $(AM_LDADD)
main_no_pie_DEPENDENCIES = libfoo.so
main_no_pie_LDFLAGS = $(LDFLAGS_local) -no-pie

# With an rpath already present, --set-rpath moves .dynstr but not .dynamic;
# see strip-gap-rewrite.sh.
main_no_pie_rpath_SOURCES = main.c
main_no_pie_rpath_CFLAGS = -fno-pie
main_no_pie_rpath_LDADD = -lfoo $(AM_LDADD)
main_no_pie_rpath_DEPENDENCIES = libfoo.so
main_no_pie_rpath_LDFLAGS = $(LDFLAGS_local) -no-pie -Wl,-rpath,/nonexistent

# Non-PIE binary with a max-page-size larger than the runtime page size. On
# 32-bit targets this makes patchelf relocate .dynamic into the read-only first
# segment; see large-page-dynamic.sh.
large_page_SOURCES = simple.c
large_page_CFLAGS = -fno-pie
large_page_LDFLAGS = $(LDFLAGS_local) -no-pie -Wl,-z,max-page-size=0x200000

# Variant of main that retains named SECTION symbols in .symtab (via
# --emit-relocs), so the symbol-table rewrite can be checked for corruption.
main_emit_relocs_SOURCES = main.c
main_emit_relocs_CFLAGS =
main_emit_relocs_LDADD = -lfoo $(AM_LDADD)
main_emit_relocs_DEPENDENCIES = libfoo.so
main_emit_relocs_LDFLAGS = $(LDFLAGS_local) -Wl,--emit-relocs

# Test helper: page-aligns an ELF's section header table.
pad_to_page_SOURCES = pad-to-page.c
pad_to_page_CFLAGS =

# Native ELF fixtures exercise section-index sh_info without experimental CREL support.
check_PROGRAMS += section-info section-info-no-pie
section_info_SOURCES = section-info.c
section_info_CFLAGS = -fPIE
section_info_LDFLAGS = -pie
section_info_no_pie_SOURCES = section-info.c
section_info_no_pie_CFLAGS = -fno-pie
section_info_no_pie_LDFLAGS = -no-pie

main_scoped_SOURCES = main.c
main_scoped_LDADD = -lfoo-scoped $(AM_LDADD)
main_scoped_DEPENDENCIES = libfoo-scoped.so
main_scoped_LDFLAGS = $(LDFLAGS_local)

big-dynstr.c: main.c
	cat $< > big-dynstr.c
	i=1; while [ $$i -le 2000 ]; do echo "void f$$i(void) { };"; i=$$(($$i + 1)); done >> big-dynstr.c

nodist_big_dynstr_SOURCES = big-dynstr.c
big_dynstr_LDADD = -lfoo $(AM_LDADD)
big_dynstr_DEPENDENCIES = libfoo.so
big_dynstr_LDFLAGS = $(LDFLAGS_local)

# somehow bug does not trigger if we use
# normal autotools rules to build the program:
# https://github.com/NixOS/patchelf/pull/303
libbig-dynstr.so: big-dynstr.c
	$(CC) -fPIC -shared -o $@ $<
libbig-dynstr.debug: libbig-dynstr.so
	$(STRIP) --only-keep-debug libbig-dynstr.so -o libbig-dynstr.debug
check_DATA = libbig-dynstr.debug


# declare local shared libraries as programs as:
# - without libtool, only archives (static libraries) can be built by automake
# - with libtool, it is difficult to control options
# - with libtool, it is not possible to compile convenience *dynamic* libraries :-(
check_PROGRAMS += libfoo.so libfoo-scoped.so libbar.so libbar-scoped.so libsimple.so libsimple-execstack.so libbuildid.so libtoomanystrtab.so many-syms-no-pie notes-after-interp \
                  phdr-corruption.so pht-collision.so libcustom-init.so many-syms-main libmany-syms.so liboveralign.so libshared-rpath.so

libbuildid_so_SOURCES = simple.c
libbuildid_so_LDFLAGS = $(LDFLAGS_sharedlib) -Wl,--build-id

libfoo_so_SOURCES = foo.c
libfoo_so_LDADD = -lbar $(AM_LDADD)
libfoo_so_DEPENDENCIES = libbar.so
libfoo_so_LDFLAGS = $(LDFLAGS_sharedlib)

libfoo_scoped_so_SOURCES = foo.c
libfoo_scoped_so_LDADD = -lbar-scoped $(AM_LDADD)
libfoo_scoped_so_DEPENDENCIES = libbar-scoped.so
libfoo_scoped_so_LDFLAGS = $(LDFLAGS_sharedlib)

libbar_so_SOURCES = bar.c
libbar_so_LDFLAGS = $(LDFLAGS_sharedlib) -Wl,-rpath,`pwd`/no-such-path

libbar_scoped_so_SOURCES = bar.c
libbar_scoped_so_LDFLAGS = $(LDFLAGS_sharedlib)

libsimple_so_SOURCES = simple.c
libsimple_so_LDFLAGS = $(LDFLAGS_sharedlib) -Wl,-z,noexecstack

libcustom_init_so_SOURCES = custom-init.c
libcustom_init_so_LDFLAGS = $(LDFLAGS_sharedlib) -Wl,-init,my_init

liboveralign_so_SOURCES = simple.c
liboveralign_so_LDFLAGS = $(LDFLAGS_sharedlib) -Wl,-z,max-page-size=0x10000

libshared_rpath_so_SOURCES = shared-rpath.c
libshared_rpath_so_LDFLAGS = $(LDFLAGS_sharedlib) -Wl,-rpath=a_symbol_name

libsimple_execstack_so_SOURCES = simple.c
libsimple_execstack_so_LDFLAGS = $(LDFLAGS_sharedlib) -Wl,-z,execstack

too_many_strtab_SOURCES = too-many-strtab.c too-many-strtab2.s
libtoomanystrtab_so_SOURCES = too-many-strtab.c too-many-strtab2.s
libtoomanystrtab_so_LDFLAGS = $(LDFLAGS_sharedlib)

many_syms_main_SOURCES = many-syms-main.c 
many_syms_main_LDFLAGS = $(LDFLAGS_local) 
many_syms_main_LDADD = -lmany-syms $(AM_LDADD)
many_syms_main_DEPENDENCIES = libmany-syms.so
many_syms_main_CFLAGS = -pie -fPIE
many_syms_no_pie_SOURCES = many-syms-main.c
many_syms_no_pie_CFLAGS = -fno-pie
many_syms_no_pie_LDFLAGS = $(LDFLAGS_local) -no-pie -Wl,-z,noseparate-code -Wl,--hash-style=both -Wl,-rpath,/nonexistent
many_syms_no_pie_LDADD = -lmany-syms $(AM_LDADD)
many_syms_no_pie_DEPENDENCIES = libmany-syms.so
notes_after_interp_SOURCES = notes-after-interp.c notes-after-interp.ld
notes_after_interp_CFLAGS = -fno-pie
notes_after_interp_LDFLAGS = $(LDFLAGS_local) -no-pie -Wl,-T,$(srcdir)/notes-after-interp.ld
libmany_syms_so_SOURCES = many-syms.c
libmany_syms_so_LDFLAGS = $(LDFLAGS_sharedlib)

no_rpath_SOURCES = no-rpath.c
# no -fpic for no-rpath.o
no_rpath_CFLAGS =
no_rpath_LDFLAGS =

contiguous_note_sections_SOURCES = contiguous-note-sections.s contiguous-note-sections.ld
contiguous_note_sections_LDFLAGS = -nostdlib -T $(srcdir)/contiguous-note-sections.ld
contiguous_note_sections_CFLAGS = -pie

phdr_corruption_so_SOURCES = void.c phdr-corruption.ld
phdr_corruption_so_LDFLAGS = -nostdlib -shared -Wl,-T$(srcdir)/phdr-corruption.ld
phdr_corruption_so_CFLAGS =

pht_collision_so_SOURCES = pht-collision.c pht-collision.ld
pht_collision_so_LDFLAGS = -nostdlib -shared -Wl,-T$(srcdir)/pht-collision.ld
pht_collision_so_CFLAGS =

many-syms.c:
	i=1; while [ $$i -le 2000 ]; do echo "void f$$i() {};"; i=$$(($$i + 1)); done > $@

many-syms-main.c:
	echo "int main() {" > $@
	i=1; while [ $$i -le 2000 ]; do echo "void f$$i(); f$$i();"; i=$$(($$i + 1)); done >> $@
	echo "}" >> $@

