# sort bin.csv (portable awk, no gawk extensions)

BEGIN {
    FS=","
}

NR == 1 {
    header = $0
    next
}

NR > 1 {
    key = $1 ":" $4
    if (!(key in lines)) {
        keys[++n] = key
    }
    lines[key] = $0
}

END {
    # shell sort: string compare on BIN, numeric compare on length
    gap = int(n / 2)
    while (gap > 0) {
        for (i = gap + 1; i <= n; i++) {
            k = keys[i]
            j = i
            while (j > gap && key_cmp(keys[j - gap], k) > 0) {
                keys[j] = keys[j - gap]
                j -= gap
            }
            keys[j] = k
        }
        gap = int(gap / 2)
    }

    print header > to
    for (i = 1; i <= n; i++) {
        print lines[keys[i]] > to
    }
}

function key_cmp(k1, k2,    a1, a2, l1, l2) {
    split(k1, a1, ":")
    split(k2, a2, ":")

    if ((a1[1] "") < (a2[1] "")) return -1
    if ((a1[1] "") > (a2[1] "")) return 1

    l1 = a1[2] + 0
    l2 = a2[2] + 0
    if (l1 < l2) return -1
    if (l1 > l2) return 1
    return 0
}
