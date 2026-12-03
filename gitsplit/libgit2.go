package gitsplit

/*
#cgo pkg-config: libgit2
#include <git2.h>

static int gitsplit_disable_owner_validation(void) {
	return git_libgit2_opts(GIT_OPT_SET_OWNER_VALIDATION, 0);
}
*/
import "C"

// Repositories are usually bind-mounted into the container and owned by
// another user than the one running gitsplit: libgit2 would refuse to open
// them, as git does without safe.directory.
func init() {
	if C.gitsplit_disable_owner_validation() < 0 {
		panic("failed to disable libgit2 owner validation")
	}
}
