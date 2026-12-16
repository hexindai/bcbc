BEGIN {

  if (bin=="" || len=="" || binfile =="") {
    print "bin, len and binfile are required"; exit 1
  }

  if ((len - length(bin)) < 0) {
    print "len should be longer than bin's length"; exit 1
  }

  srand()

  cmd = "curl -s -S -G -d \"cardNo=" random_bank(bin, len)
  cmd = cmd "&_input_charset=utf-8&cardBinCheck=true\" "
  cmd = cmd "https://ccdcapi.alipay.com/validateAndCacheCardInfo.json"

  # random_bank(bin, len)
  result = ""

  while ((cmd | getline line) > 0) {
      result = result line
  }
  close(cmd)

  # print response result
  if (debug) {
    print "[DEBUG] " result
  }

  dumbParseJson(result, obj)

  if (obj["validated"]) {
    printf "%s,%s,%s,%s\n", bin, obj["bank"], obj["cardType"], len >> binfile
  } else {
    print "BAD CARD BIN" > "/dev/stderr"; exit 1
  }
}

function random_bank(bin, len,    i, j) {
  j = len - length(bin)
  for (i=0; i<j; i++) {
    bin = bin int(rand() * 10)
  }
  return bin
}

function dumbParseJson(json, obj,    s) {
  obj["validated"] = 0
  obj["cardType"] = ""
  obj["bank"] = ""

  if (match(json, /"cardType":"[^"]*"/)) {
    s = substr(json, RSTART, RLENGTH)
    sub(/^"cardType":"/, "", s)
    sub(/"$/, "", s)
    obj["cardType"] = s
  }
  if (match(json, /"bank":"[^"]*"/)) {
    s = substr(json, RSTART, RLENGTH)
    sub(/^"bank":"/, "", s)
    sub(/"$/, "", s)
    obj["bank"] = s
  }
  if (match(json, /"validated":true/)) {
    obj["validated"] = 1
  }
}
