package com.example.tax.dto;

import java.util.Collections;
import java.util.List;

public class Page<T> {

    private final List<T> items;
    private final int offset;
    private final int page;
    private final int size;
    private final long total;

    public Page(List<T> items, int page, int size, long total) {
        this(items, page, size, total, false);
    }

    private Page(List<T> items, int offsetOrPage, int size, long total, boolean offsetMode) {
        this.items = items == null ? Collections.emptyList() : items;
        this.size = Math.max(size, 1);
        this.offset = offsetMode
                ? Math.max(offsetOrPage, 0)
                : (Math.max(offsetOrPage, 1) - 1) * this.size;
        this.page = this.offset / this.size + 1;
        this.total = Math.max(total, 0L);
    }

    public static <T> Page<T> ofOffset(List<T> items, int offset, int size, long total) {
        return new Page<>(items, offset, size, total, true);
    }

    public List<T> getItems() {
        return items;
    }

    public int getPage() {
        return page;
    }

    public int getOffset() {
        return offset;
    }

    public int getSize() {
        return size;
    }

    public long getTotal() {
        return total;
    }

    public int getTotalPages() {
        if (total <= 0) {
            return 0;
        }
        return (int) ((total + size - 1) / size);
    }

    public boolean isHasPrevious() {
        return offset > 0;
    }

    public boolean isHasNext() {
        return (long) offset + size < total;
    }

    public int getPreviousPage() {
        return Math.max(page - 1, 1);
    }

    public int getPreviousOffset() {
        return Math.max(offset - size, 0);
    }

    public int getNextPage() {
        return Math.min(page + 1, Math.max(getTotalPages(), 1));
    }

    public int getNextOffset() {
        return isHasNext() ? offset + size : offset;
    }

    public int getFromRow() {
        return total == 0 || offset >= total ? 0 : offset + 1;
    }

    public int getToRow() {
        if (total == 0 || offset >= total) {
            return 0;
        }
        return (int) Math.min((long) offset + size, total);
    }
}
