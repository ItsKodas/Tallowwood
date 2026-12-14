func test_the_vpn_comes_first(t):
	var found := PcAddresses.sorted(["fe80::1", "192.168.1.20", "127.0.0.1", "100.101.102.103", "169.254.9.9", "26.12.34.56", "10.0.0.5"])
	t.eq(found, [
		{"address": "26.12.34.56", "from": "Radmin VPN"},
		{"address": "100.101.102.103", "from": "Tailscale"},
		{"address": "192.168.1.20", "from": PcAddresses.SAME_HOUSE},
		{"address": "10.0.0.5", "from": PcAddresses.SAME_HOUSE},
	], "only the ones worth giving out")

func test_knows_where_each_address_is_from(t):
	var expected := {
		"26.0.0.1": "Radmin VPN", "27.0.0.1": "Other", "100.64.0.1": "Tailscale", "100.127.255.254": "Tailscale",
		"100.63.0.1": "Other", "100.128.0.1": "Other", "172.16.0.1": PcAddresses.SAME_HOUSE, "172.31.0.1": PcAddresses.SAME_HOUSE,
		"172.32.0.1": "Other", "192.169.0.1": "Other",
	}
	for address in expected:
		t.eq(PcAddresses.sorted([address]), [{"address": address, "from": expected[address]}], address)

func test_only_a_vpn_reaches_friends_at_home(t):
	t.ok(PcAddresses.has_vpn(PcAddresses.sorted(["192.168.1.2", "26.1.1.1"])), "Radmin")
	t.ok(PcAddresses.has_vpn(PcAddresses.sorted(["100.64.1.1"])), "Tailscale")
	t.ok(not PcAddresses.has_vpn(PcAddresses.sorted(["192.168.1.2"])), "neither")

func test_lists_the_ones_that_only_work_at_home(t):
	t.eq(PcAddresses.in_the_house(PcAddresses.sorted(["192.168.1.2", "26.1.1.1", "10.0.0.5"])), "192.168.1.2, 10.0.0.5", "two")
	t.eq(PcAddresses.in_the_house(PcAddresses.sorted(["26.1.1.1"])), "", "none")

func test_tidies_what_people_type_or_paste(t):
	for typed in ["26.12.34.56", "  26.12.34.56\n", "26.12.34.56:24680", "26 . 12.34.56", "\"26.12.34.56\"", "26.12.34.56."]:
		t.eq(PcAddresses.tidy(typed), "26.12.34.56", typed)
	for typed in ["", "sam", "26.12.34", "26.12.34.560", "26,12,34,56,78", "http://26.12.34.56", "fe80::1"]:
		t.eq(PcAddresses.tidy(typed), "", "not usable: " + typed)
	t.eq(PcAddresses.tidy("26,12,34,56"), "26.12.34.56", "commas")

# Friends may paste everything the host sent.
func test_finds_the_address_in_a_pasted_message(t):
	t.eq(PcAddresses.tidy(ConnectWords.invitation({"address": "26.12.34.56", "from": PcAddresses.RADMIN})), "26.12.34.56", "the message from Copy")
	t.ok(ConnectWords.invitation({"address": "26.12.34.56", "from": PcAddresses.RADMIN}).contains("Only I'll read it."), "and it says what the game notes")
	t.eq(PcAddresses.tidy("It's 26.12.34.56, mate"), "26.12.34.56", "in a sentence")
	t.eq(PcAddresses.tidy("26.12.34.56 or 100.64.0.2"), "", "which one?")
	t.eq(PcAddresses.tidy("version 1.2.3 of the game"), "", "none")
