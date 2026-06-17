#include <stdio.h>

typedef struct {
    int threshold;
    int drops;
    int eggs_used;
    int broken_eggs;
    int last_broken;
} Result;

static Result find_threshold(int floors, int hidden_threshold) {
    int low = 1;
    int high = floors;
    int drops = 0;
    int broken_eggs = 0;
    int last_broken = 0;
    int threshold = 0;

    while (low <= high) {
        int middle = low + (high - low) / 2;
        ++drops;

        if (middle <= hidden_threshold) {
            threshold = middle;
            last_broken = 0;
            low = middle + 1;
        } else {
            ++broken_eggs;
            last_broken = 1;
            high = middle - 1;
        }
    }

    /* A broken egg cannot be reused. A surviving final egg is counted once. */
    Result result = {
        threshold,
        drops,
        broken_eggs + (last_broken ? 0 : 1),
        broken_eggs,
        last_broken
    };
    return result;
}

int main(void) {
    int floors;
    int hidden_threshold;

    printf("Input the number of floors N: ");
    if (scanf("%d", &floors) != 1 || floors < 1) {
        fprintf(stderr, "N must be a positive integer.\n");
        return 1;
    }

    printf("Input the hidden threshold K (0 <= K <= N): ");
    if (scanf("%d", &hidden_threshold) != 1 ||
        hidden_threshold < 0 || hidden_threshold > floors) {
        fprintf(stderr, "K must satisfy 0 <= K <= N.\n");
        return 1;
    }

    Result result = find_threshold(floors, hidden_threshold);
    printf("Detected threshold: %d\n", result.threshold);
    printf("Total drops: %d\n", result.drops);
    printf("Total eggs used: %d\n", result.eggs_used);
    printf("Broken eggs: %d\n", result.broken_eggs);
    printf("Last egg broken: %s\n", result.last_broken ? "yes" : "no");
    return 0;
}
