import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static values = {
    data: Array,
  };

  connect() {
    this.renderChart();
  }

  renderChart() {
    const ctx = this.element.getContext("2d");

    // Parse data from stimulus value
    const snapshots = this.dataValue;

    // Group snapshots by quarter and take the last snapshot in each quarter
    const quarterMap = new Map();

    snapshots.forEach((snapshot) => {
      const date = new Date(snapshot.date);
      const month = date.getMonth();
      const quarter = Math.floor(month / 3) + 1;
      const year = date.getFullYear();
      const quarterKey = `${year}-Q${quarter}`;

      // Keep the last (most recent) snapshot for each quarter
      if (!quarterMap.has(quarterKey) || new Date(snapshot.date) > new Date(quarterMap.get(quarterKey).date)) {
        quarterMap.set(quarterKey, {
          ...snapshot,
          quarterLabel: `Q${quarter} ${year}`,
          quarterKey: quarterKey
        });
      }
    });

    // Convert to array and sort by quarter
    const quarterlyData = Array.from(quarterMap.values()).sort((a, b) => {
      return new Date(a.date) - new Date(b.date);
    });

    const labels = quarterlyData.map((s) => s.quarterLabel);
    const data = quarterlyData.map((s) => s.word_count);

    // Use globally loaded Chart.js
    new window.Chart(ctx, {
      type: "line",
      data: {
        labels: labels,
        datasets: [
          {
            label: "Word Count",
            data: data,
            borderColor: "rgb(37, 99, 235)", // blue-600
            backgroundColor: "rgba(37, 99, 235, 0.1)",
            fill: true,
            tension: 0, // No smoothing - show sharp changes
            pointRadius: 0, // Hide points
            pointHoverRadius: 6, // Show on hover
            borderWidth: 2,
          },
        ],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        interaction: {
          intersect: false,
          mode: "index",
        },
        plugins: {
          legend: {
            display: false,
          },
          tooltip: {
            callbacks: {
              label: function (context) {
                return context.parsed.y.toLocaleString() + " words";
              },
            },
          },
        },
        scales: {
          y: {
            beginAtZero: false,
            ticks: {
              callback: function (value) {
                return value.toLocaleString();
              },
            },
          },
          x: {
            ticks: {
              maxRotation: 45,
              minRotation: 45,
            },
          },
        },
      },
    });
  }
}
