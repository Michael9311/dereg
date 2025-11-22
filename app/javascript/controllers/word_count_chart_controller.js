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

    // Sample data to show approximately quarterly points
    const sampledData = [];
    const sampleRate = Math.ceil(snapshots.length / 32); // ~8 years * 4 quarters

    for (let i = 0; i < snapshots.length; i += sampleRate) {
      sampledData.push(snapshots[i]);
    }
    // Always include the last point
    if (snapshots.length > 0 && sampledData[sampledData.length - 1] !== snapshots[snapshots.length - 1]) {
      sampledData.push(snapshots[snapshots.length - 1]);
    }

    const labels = sampledData.map((s) => {
      const date = new Date(s.date);
      const month = date.getMonth();
      const quarter = Math.floor(month / 3) + 1;
      const year = date.getFullYear();
      return `Q${quarter} ${year}`;
    });
    const data = sampledData.map((s) => s.word_count);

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
