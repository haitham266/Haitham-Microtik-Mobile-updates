# HMM Telegram Bot - router scripts (test)
# key: (set by link line)
# remove old copy first
:foreach s in=[/system script find where name~"hmm-tg"] do={/system script remove $s}
:foreach s in=[/system scheduler find where name~"hmm-tg"] do={/system scheduler remove $s}
:delay 1s
/system script add name=hmm-tg-conf owner=admin source="
:global tgKey; :if ([:len \$tgKey] = 0) do={ :set tgKey \"\" }
:global tgUrl \"https://hmm-ai-proxy-vercel.vercel.app/tg\";
:global tgFeatures \"\";
:global tgIfaces \"\";
:global tgStockMin \"20\";
:global tgCmdId \"\"; :global tgCmdType \"\"; :global tgCmdArg \"\";
:global tgNow 0; :global tgLogCount 0; :global tgInetUp 1; :global tgInetDownAt 0; :global tgExpCnt 0;
"
/system script add name=hmm-tg-enc owner=admin source="
:global tgEnc do={
  :local s [:tostr \$1]; :local out \"\";
  :local ok \"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789:.,|/_-=\";
  :for i from=0 to=([:len \$s]-1) do={
    :local c [:pick \$s \$i];
    :if (\$c = \" \") do={ :set out (\$out . \"%20\") }
    else={ :if ([:find \$ok \$c] >= 0) do={ :set out (\$out . \$c) } }
  }
  :return \$out;
};
"
/system script add name=hmm-tg-evt owner=admin source="
:global tgKey; :global tgUrl; :global tgEnc;
:local t [\$tgEnc \$1]; :local a [\$tgEnc \$2]; :local b [\$tgEnc \$3]; :local c [\$tgEnc \$4]; :local d [\$tgEnc \$5];
:do { /tool fetch mode=https check-certificate=no output=none url=(\$tgUrl . \"?op=event&k=\" . \$tgKey . \"&type=\" . \$t . \"&d1=\" . \$a . \"&d2=\" . \$b . \"&d3=\" . \$c . \"&d4=\" . \$d) } on-error={}
"
/system script add name=hmm-tg-beacon owner=admin source="
:global tgKey; :global tgUrl; :global tgEnc;
:local up [/system resource get uptime];
:local cpu [/system resource get cpu-load];
:local memT [/system resource get total-memory]; :local memF [/system resource get free-memory];
:local mem (100 - (\$memF * 100 / \$memT));
:local temp \"\"; :do { :set temp [/system health get temperature] } on-error={}
:local act [:len [/ip hotspot active find]];
:local ver [/system resource get version];
:local brd [/system resource get board-name];
:local url (\$tgUrl . \"?op=beacon&k=\" . \$tgKey . \"&up=\" . [\$tgEnc \$up] . \"&cpu=\" . \$cpu . \"&mem=\" . \$mem . \"&temp=\" . [\$tgEnc \$temp] . \"&act=\" . \$act . \"&ver=\" . [\$tgEnc \$ver] . \"&brd=\" . [\$tgEnc \$brd]);
:do { /tool fetch mode=https check-certificate=no dst-path=hmm-tg-resp.rsc url=\$url } on-error={}
:delay 2s;
:do { /import file-name=hmm-tg-resp.rsc } on-error={}
:do { /file remove hmm-tg-resp.rsc } on-error={}
:do { /system script run hmm-tg-ensure } on-error={}
"
/system script add name=hmm-tg-ensure owner=admin source="
:global tgFeatures; :global tgIfaces;
:local has do={ :return ([:find \$tgFeatures \$1] >= 0) };
:if ([\$has \"loop\"]) do={
  :foreach i in=[/interface ethernet find] do={ :do { /interface ethernet set \$i loop-protect=on } on-error={} }
}
:if ([\$has \"dhcp_rogue\"]) do={
  :foreach s in=[/ip dhcp-server find] do={
    :local ifc [/ip dhcp-server get \$s interface];
    :if ([:len [/ip dhcp-server alert find where interface=\$ifc]] = 0) do={
      :do { /ip dhcp-server alert add interface=\$ifc valid-server=\"\" disabled=no alert-timeout=1m on-alert=hmm-tg-noop } on-error={}
    }
  }
} else={
  :foreach a in=[/ip dhcp-server alert find where on-alert=hmm-tg-noop] do={ :do { /ip dhcp-server alert remove \$a } on-error={} }
}
:if ([\$has \"dhcp_back\"]) do={
  :foreach s in=[/ip dhcp-server find] do={ :do { /ip dhcp-server set \$s lease-script=hmm-tg-lease } on-error={} }
} else={
  :foreach s in=[/ip dhcp-server find] do={ :if ([/ip dhcp-server get \$s lease-script] = \"hmm-tg-lease\") do={ :do { /ip dhcp-server set \$s lease-script=\"\" } on-error={} } }
}
:if ([\$has \"netwatch\"]) do={
  :foreach n in=[/tool netwatch find] do={
    :local h [/tool netwatch get \$n host];
    /tool netwatch set \$n up-script=(\"/system script run hmm-tg-nw-up\") down-script=(\"/system script run hmm-tg-nw-down\") comment=([/tool netwatch get \$n comment]);
  }
} else={
  :foreach n in=[/tool netwatch find] do={
    :if ([/tool netwatch get \$n up-script] = \"/system script run hmm-tg-nw-up\") do={ /tool netwatch set \$n up-script=\"\" down-script=\"\" }
  }
}
"
/system script add name=hmm-tg-noop owner=admin source=":put 1"
/system script add name=hmm-tg-nw-up owner=admin source="
:global tgKey; :global tgUrl; :global tgEnc;
:local h \$\"host\";
:do { /tool fetch mode=https check-certificate=no output=none url=(\$tgUrl . \"?op=event&k=\" . \$tgKey . \"&type=nw&d1=\" . [\$tgEnc \$h] . \"&d2=up&d3=\" . [\$tgEnc \$h]) } on-error={}
"
/system script add name=hmm-tg-nw-down owner=admin source="
:global tgKey; :global tgUrl; :global tgEnc;
:local h \$\"host\";
:do { /tool fetch mode=https check-certificate=no output=none url=(\$tgUrl . \"?op=event&k=\" . \$tgKey . \"&type=nw&d1=\" . [\$tgEnc \$h] . \"&d2=down&d3=\" . [\$tgEnc \$h]) } on-error={}
"
/system script add name=hmm-tg-lease owner=admin source="
:global tgKey; :global tgUrl; :global tgEnc;
:if (\$leaseBound = 1) do={
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$tgUrl . \"?op=event&k=\" . \$tgKey . \"&type=lease&d1=\" . [\$tgEnc \$leaseActMAC] . \"&d2=\" . [\$tgEnc \$leaseActIP] . \"&d3=\" . [\$tgEnc \$leaseServerName]) } on-error={}
}
"
/system script add name=hmm-tg-watch owner=admin source="
:global tgKey; :global tgUrl; :global tgEnc; :global tgLogCount; :global tgFeatures;
:local total [:len [/log find]];
:if (\$tgLogCount = 0) do={ :set tgLogCount \$total }
:local new (\$total - \$tgLogCount);
:if (\$new < 0) do={ :set new 0 }
:if (\$new > 20) do={ :set new 20 }
:set tgLogCount \$total;
:if (\$new > 0) do={
  :local all [/log print as-value];
  :local start ([:len \$all] - \$new);
  :for i from=\$start to=([:len \$all]-1) do={
    :local m (\$all->\$i); :local msg (\$m->\"message\"); :local topics (\$m->\"topics\");
    :if (([:find \$msg \"unknown dhcp server\"] >= 0) and ([:find \$tgFeatures \"dhcp_rogue\"] >= 0)) do={
      :local mac \"\"; :local ip \"\";
      :local p [:find \$msg \"mac \"]; :if (\$p >= 0) do={ :set mac [:pick \$msg (\$p+4) (\$p+21)] }
      :local q [:find \$msg \" ip \"]; :if (\$q >= 0) do={ :set ip [:pick \$msg (\$q+4) (\$q+20)] }
      :do { /system script run hmm-tg-evt } on-error={}
    }
    :if (([:find \$msg \"loop detected\"] >= 0) and ([:find \$tgFeatures \"loop\"] >= 0)) do={
      :local ifc [:pick \$msg 0 [:find \$msg \" \"]];
      :do { /tool fetch mode=https check-certificate=no output=none url=(\$tgUrl . \"?op=event&k=\" . \$tgKey . \"&type=loop&d1=\" . [\$tgEnc \$ifc]) } on-error={}
    }
    :if (([:find \$msg \"logged in\"] >= 0) and ([:find \$topics \"account\"] >= 0) and ([:find \$tgFeatures \"router_login\"] >= 0)) do={
      :local u \"\"; :local fr \"\";
      :local p [:find \$msg \"user \"]; :if (\$p >= 0) do={ :local r [:find \$msg \" \" (\$p+5)]; :if (\$r > \$p) do={ :set u [:pick \$msg (\$p+5) \$r] } }
      :local q [:find \$msg \"from \"]; :if (\$q >= 0) do={ :local r2 [:find \$msg \" \" (\$q+5)]; :if (\$r2 > \$q) do={ :set fr [:pick \$msg (\$q+5) \$r2] } else={ :set fr [:pick \$msg (\$q+5) [:len \$msg]] } }
      :do { /tool fetch mode=https check-certificate=no output=none url=(\$tgUrl . \"?op=event&k=\" . \$tgKey . \"&type=rlogin&d1=\" . [\$tgEnc \$u] . \"&d2=\" . [\$tgEnc \$fr]) } on-error={}
    }
    :if (([:find \$msg \"logged in\"] >= 0) and ([:find \$topics \"hotspot\"] >= 0) and ([:find \$tgFeatures \"card_login\"] >= 0)) do={
      :local u2 \$msg;
      :local p [:find \$msg \" (\"]; :if (\$p >= 0) do={ :set u2 [:pick \$msg 0 \$p] }
      :local prof \"\"; :do { :set prof [/ip hotspot user get [find name=\$u2] profile] } on-error={}
      :do { /tool fetch mode=https check-certificate=no output=none url=(\$tgUrl . \"?op=event&k=\" . \$tgKey . \"&type=login&d1=\" . [\$tgEnc \$u2] . \"&d2=\" . [\$tgEnc \$prof]) } on-error={}
    }
  }
}
:if ([:find \$tgFeatures \"inet\"] >= 0) do={
  :local upNow false;
  :do { :set upNow ([:len [/ping 1.1.1.1 count=1 interval=500ms as-value]] > 0) } on-error={}
  :if (\$upNow and (\$tgInetUp = 0)) do={
    :do { /tool fetch mode=https check-certificate=no output=none url=(\$tgUrl . \"?op=event&k=\" . \$tgKey . \"&type=inet&d1=\" . \$tgInetDownAt) } on-error={}
  }
  :if (\$upNow) do={ :set tgInetUp 1; :set tgInetDownAt 0 }
  :if (!\$upNow) do={ :set tgInetUp 0; :set tgInetDownAt (\$tgInetDownAt + 30) }
}
:set tgExpCnt (\$tgExpCnt + 1)
:if (\$tgExpCnt >= 120) do={
  :set tgExpCnt 0
  :local d2 [/system clock get date]
  :local mstr2 \"janfebmaraprmayjunjulaugsepoctnovdec\"
  :local mm2 (([:find \$mstr2 [:pick \$d2 0 3]] / 3) + 1)
  :local dd2 [:tonum [:pick \$d2 4 6]]
  :local yy2 [:tonum [:pick \$d2 7 11]]
  :local mm2s (\$mm2 . \"\"); :if (\$mm2 < 10) do={ :set mm2s (\"0\" . \$mm2) }
  :local dd2s (\$dd2 . \"\"); :if (\$dd2 < 10) do={ :set dd2s (\"0\" . \$dd2) }
  :local today (\$yy2 . \$mm2s . \$dd2s)
  :foreach u in=[/ip hotspot user find where comment~\"tg-bot exp=\"] do={
    :local cm [/ip hotspot user get \$u comment]
    :local pp [:find \$cm \"exp=\"]
    :if (\$pp >= 0) do={
      :local ex [:pick \$cm (\$pp+4) (\$pp+12)]
      :if (\$ex < \$today) do={ :do { /ip hotspot user set \$u disabled=yes } on-error={} }
    }
  }
}
"
/system script add name=hmm-tg-cmd owner=admin source="
:global tgKey; :global tgUrl; :global tgEnc; :global tgCmdId; :global tgCmdType; :global tgCmdArg;
:if ([:len \$tgCmdId] = 0) do={ :return 0 }
:local base (\$tgUrl . \"?op=result&k=\" . \$tgKey . \"&id=\" . \$tgCmdId);
:local ok 1;
:if (\$tgCmdType = \"status\") do={
  :local up [/system resource get uptime]; :local cpu [/system resource get cpu-load];
  :local memT [/system resource get total-memory]; :local memF [/system resource get free-memory];
  :local mem (100 - (\$memF * 100 / \$memT));
  :local temp \"\"; :do { :set temp [/system health get temperature] } on-error={}
  :local act [:len [/ip hotspot active find]];
  :local ver [/system resource get version]; :local brd [/system resource get board-name];
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=status&v1=\" . [\$tgEnc \$brd] . \"&v2=\" . [\$tgEnc \$ver] . \"&v3=\" . [\$tgEnc \$up] . \"&v4=\" . \$cpu . \"&v5=\" . \$mem . \"&v6=\" . [\$tgEnc \$temp] . \"&v7=\" . \$act) } on-error={}
}
:if (\$tgCmdType = \"active\") do={
  :local names \"\"; :local n 0;
  :foreach a in=[/ip hotspot active find] do={
    :if (\$n < 15) do={ :local u [/ip hotspot active get \$a user]; :set names (\$names . \$u . \"|\"); :set n (\$n+1) }
  }
  :local tot [:len [/ip hotspot active find]];
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=active&v1=\" . \$tot . \"&v2=\" . [\$tgEnc \$names]) } on-error={}
}
:if (\$tgCmdType = \"aps\") do={
  :local list \"\"; :local up 0; :local dn 0;
  :foreach w in=[/tool netwatch find] do={
    :local h [/tool netwatch get \$w host]; :local st [/tool netwatch get \$w status];
    :if (\$st = \"up\") do={ :set up (\$up+1) } else={ :set dn (\$dn+1) }
    :set list (\$list . \$h . \"=\" . \$st . \"|\");
  }
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=aps&v1=\" . \$up . \"&v2=\" . \$dn . \"&v3=\" . [\$tgEnc \$list]) } on-error={}
}
:if (\$tgCmdType = \"pkglist\") do={
  :local list \"\";
  :foreach p in=[/ip hotspot user profile find] do={ :set list (\$list . [/ip hotspot user profile get \$p name] . \"|\") }
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=pkglist&v1=\" . [\$tgEnc \$list]) } on-error={}
}
:if (\$tgCmdType = \"gencard\") do={
  :local t [:tostr [/system clock get time]];
  :local digits ([:pick \$t 0 2] . [:pick \$t 3 5] . [:pick \$t 6 8]);
  :local cnt [:len [/ip hotspot user find]];
  :local code (\$digits . \$cnt);
  :do { /ip hotspot user add name=\$code password=\$code profile=\$tgCmdArg comment=\"tg-bot\" } on-error={ :set ok 0 }
  :if (\$ok = 1) do={
    :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=gencard&v1=\" . \$code . \"&v2=\" . [\$tgEnc \$tgCmdArg]) } on-error={}
  } else={
    :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=err&v1=gencard\") } on-error={}
  }
}
:if (\$tgCmdType = \"umprofiles\") do={
  :local list \"\";
  :foreach p in=[/tool user-manager profile find] do={ :set list (\$list . [/tool user-manager profile get \$p name] . \"|\") }
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=umprofiles&v1=\" . [\$tgEnc \$list]) } on-error={}
}
:if (\$tgCmdType = \"hsservers\") do={
  :local list \"\";
  :foreach h in=[/ip hotspot find] do={ :set list (\$list . [/ip hotspot get \$h name] . \"|\") }
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=hsservers&v1=\" . [\$tgEnc \$list]) } on-error={}
}
:if (\$tgCmdType = \"gencard2\") do={
  :local parts {}; :local cur \"\";
  :for i from=0 to=([:len \$tgCmdArg]-1) do={
    :local ch [:pick \$tgCmdArg \$i (\$i+1)]
    :if (\$ch = \"~\") do={ :set parts (\$parts , \$cur); :set cur \"\" } else={ :set cur (\$cur . \$ch) }
  }
  :set parts (\$parts , \$cur);
  :local kind (\$parts->0); :local prof (\$parts->1); :local srv (\$parts->2);
  :local mb [:tonum (\$parts->3)]; :local days [:tonum (\$parts->4)]; :local hrs [:tonum (\$parts->5)];
  :local creds (\$parts->6); :local cdmode (\$parts->7); :local nm (\$parts->8); :local n [:tonum (\$parts->9)];
  :if (\$n < 1) do={ :set n 1 }
  :if (\$n > 100) do={ :set n 100 }
  :local codes \"\"; :local made 0;
  :for idx from=1 to=\$n do={
    :local t [:tostr [/system clock get time]]
    :local digits ([:pick \$t 0 2] . [:pick \$t 3 5] . [:pick \$t 6 8])
    :local cnt [:len [/ip hotspot user find]]
    :local uname \$nm;
    :if ((\$cdmode = \"auto\") or (\$n > 1)) do={ :set uname (\$digits . \$cnt . \$idx) }
    :local upass \$uname;
    :if (\$creds = \"up\") do={ :set upass (\$uname . [:pick \$digits 4 6]) }
    :local ok2 1;
    :if (\$kind = \"um\") do={
      :do { /tool user-manager user add customer=admin username=\$uname password=\$upass profile=\$prof comment=\"tg-bot\" } on-error={ :set ok2 0 }
    } else={
      :local lim 0; :if (\$mb > 0) do={ :set lim (\$mb * 1048576) }
      :local expc \"tg-bot\";
      :if (\$days > 0) do={
        :local d3 [/system clock get date]
        :local mstr3 \"janfebmaraprmayjunjulaugsepoctnovdec\"
        :local mm3 (([:find \$mstr3 [:pick \$d3 0 3]] / 3) + 1)
        :local dd3 [:tonum [:pick \$d3 4 6]]
        :local yy3 [:tonum [:pick \$d3 7 11]]
        :local ml {31;28;31;30;31;30;31;31;30;31;30;31}
        :if ((\$yy3 % 4) = 0) do={ :set (\$ml->1) 29 }
        :set dd3 (\$dd3 + \$days)
        :while (\$dd3 > (\$ml->(\$mm3-1))) do={
          :set dd3 (\$dd3 - (\$ml->(\$mm3-1))); :set mm3 (\$mm3 + 1)
          :if (\$mm3 > 12) do={ :set mm3 1; :set yy3 (\$yy3 + 1); :if ((\$yy3 % 4) = 0) do={ :set (\$ml->1) 29 } else={ :set (\$ml->1) 28 } }
        }
        :local mm3s (\$mm3 . \"\"); :if (\$mm3 < 10) do={ :set mm3s (\"0\" . \$mm3) }
        :local dd3s (\$dd3 . \"\"); :if (\$dd3 < 10) do={ :set dd3s (\"0\" . \$dd3) }
        :set expc (\"tg-bot exp=\" . \$yy3 . \$mm3s . \$dd3s)
      }
      :local srvv \$srv; :if ([:len \$srvv] = 0) do={ :set srvv \"default\" }
      :local profv \$prof; :if ([:len \$profv] = 0) do={ :set profv \"default\" }
      :do { /ip hotspot user add name=\$uname password=\$upass server=\$srvv profile=\$profv limit-bytes-total=\$lim limit-uptime=(\$hrs . \":00:00\") comment=\$expc } on-error={ :set ok2 0 }
    }
    :if (\$ok2 = 1) do={ :set made (\$made + 1); :set codes (\$codes . \$uname . \"=\" . \$upass . \"|\") }
  }
  :if (\$made > 0) do={
    :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=gencard2&v1=\" . \$made . \"&v2=\" . [\$tgEnc \$codes] . \"&v3=\" . [\$tgEnc \$prof]) } on-error={}
  } else={
    :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=err&v1=gencard2\") } on-error={}
  }
}
:if (\$tgCmdType = \"conflict\") do={
  :local found \"\"; :local cnt 0;
  :local ips [/ip arp print as-value];
  :for i from=0 to=([:len \$ips]-1) do={
    :for j from=(\$i+1) to=([:len \$ips]-1) do={
      :if (((\$ips->\$i)->\"address\") = ((\$ips->\$j)->\"address\")) do={
        :set found (\$found . ((\$ips->\$i)->\"address\") . \":\" . ((\$ips->\$i)->\"mac-address\") . \",\" . ((\$ips->\$j)->\"mac-address\") . \"|\");
        :set cnt (\$cnt+1);
      }
    }
  }
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=conflict&v1=\" . \$cnt . \"&v2=\" . [\$tgEnc \$found]) } on-error={}
}
:if (\$tgCmdType = \"stock\") do={
  :local tot [:len [/ip hotspot user find]];
  :local dis [:len [/ip hotspot user find where disabled=yes]];
  :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=stock&v1=\" . \$tot . \"&v2=\" . \$dis) } on-error={}
}
:if (\$tgCmdType = \"backup\") do={
  :do { /export compact file=hmm-tg-backup } on-error={ :set ok 0 }
  :delay 2s;
  :do { /tool fetch mode=https check-certificate=no http-method=post upload=yes src-path=hmm-tg-backup.rsc url=(\$tgUrl . \"?op=backup&k=\" . \$tgKey) } on-error={ :set ok 0 }
  :do { /file remove hmm-tg-backup.rsc } on-error={}
  :if (\$ok = 1) do={
    :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=backup\") } on-error={}
  } else={
    :do { /tool fetch mode=https check-certificate=no output=none url=(\$base . \"&rtype=err&v1=backup\") } on-error={}
  }
}
:set tgCmdId \"\";
"
/system scheduler add name=hmm-tg-beacon interval=1m on-event=hmm-tg-beacon
/system scheduler add name=hmm-tg-watch interval=30s on-event=hmm-tg-watch
# run conf + first beacon now
/system script run hmm-tg-conf
:delay 1s
/system script run hmm-tg-beacon
