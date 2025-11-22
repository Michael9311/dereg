import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static values = {
    data: Array,
  };

  connect() {
    this.renderSparkline();
  }

  renderSparkline() {
    const ctx = this.element.getContext("2d");
    const snapshots = this.dataValue;

    if (!snapshots || snapshots.length === 0) {
      return;
    }

    const labels = snapshots.map((s) => s.quarter || s.date);
    const data = snapshots.map((s) => s.word_count);

    // Use globally loaded Chart.js
    new window.Chart(ctx, {
      type: "line",
      data: {
        labels: labels,
        datasets: [
          {
            data: data,
            borderColor: "rgb(37, 99, 235)", // blue-600
            backgroundColor: "rgba(37, 99, 235, 0.1)",
            fill: true,
            tension: 0,
            pointRadius: 0,
            pointHoverRadius: 0,
            borderWidth: 1.5,
          },
        ],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: {
            display: false,
          },
          tooltip: {
            enabled: false,
          },
        },
        scales: {
          y: {
            display: false,
            beginAtZero: false,
          },
          x: {
            display: false,
          },
        },
        interaction: {
          mode: null,
        },
      },
    });
  }
}
