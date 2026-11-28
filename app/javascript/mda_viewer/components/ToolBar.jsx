import React from 'react';
import PropTypes from 'prop-types';
import saveSvgAsPng from 'save-svg-as-png';
import { select } from 'd3-selection';

function _saveAsPng() {
  const elt = select('svg').node();
  const bbox = elt.getBBox();
  saveSvgAsPng.saveSvgAsPng(elt, 'xdsm.png', {
    backgroundColor: 'white',
    width: bbox.width - 100,
    height: bbox.height - 20,
    selectorRemap: (s) => s.replace(/\.xdsm2 /g, ''),
  });
}

function _convertVariablesToCsv(connections) {
  const headers = [
    'Active',
    'From',
    'To',
    'Name',
    'Description',
    'Role',
    'Type',
    'Shape',
    'Units',
    'Init',
    'Lower',
    'Upper',
  ];
  const rows = [];
  connections.forEach((conn) => {
    const row = [];
    row.push(
      conn.active,
      conn.from,
      conn.to,
      conn.name,
      conn.desc,
      conn.role,
      conn.type,
      conn.shape
    );
    row.push(conn.units, conn.init, conn.lower, conn.upper);
    rows.push(row.join(';'));
  });
  const csv = `${headers.join(';')}\n${rows.join('\n')}\n`;
  return csv;
}

function _exportCsvVariables(connections) {
  const csv = _convertVariablesToCsv(connections);
  const filename = 'analysis.csv';
  const data = `data:application/csv;charset=utf-8,${encodeURIComponent(csv)}`;

  const link = document.createElement('a');
  link.setAttribute('href', data);
  link.setAttribute('download', filename);
  link.style.visibility = 'hidden';
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
}

class ToolBar extends React.Component {
  constructor(props) {
    super(props);
    this._exportCsv = this._exportCsv.bind(this);
  }

  _exportCsv() {
    const { db } = this.props;
    const connections = db.computeConnections();
    _exportCsvVariables(connections);
  }

  render() {
    const { api, mdaId } = this.props;
    // analysis_exports controller
    const exportBase = `/analyses/${mdaId}/exports/new`;
    const hrefOm = api.url(`${exportBase}.openmdao`);
    const hrefGemseo = api.url(`${exportBase}.gemseo?with_server=false`);
    const hrefCmdows = api.url(`${exportBase}.cmdows`);
    const hrefHtml = api.url(`${exportBase}.html`);
    const hrefHtmlVariableNames = api.url(`${exportBase}.html?edge_labels=names`);
    return (
      <div>
        <div className="btn-toolbar" role="toolbar">
          <div className="btn-group me-2" role="group">
            <a className="btn btn-primary" href={hrefOm}>
              Export Openmdao
            </a>
          </div>
          <div className="btn-group me-2" role="group">
            <a className="btn btn-primary" href={hrefGemseo}>
              Export Gemseo
            </a>
          </div>
          <div className="btn-group me-2" role="group">
            <a className="btn btn-primary" href={hrefCmdows}>
              Export Cmdows
            </a>
          </div>
          <div className="btn-group me-2" role="group">
            <button type="button" className="btn btn-primary" href="#" onClick={this._exportCsv}>
              Export Csv
            </button>
          </div>
          <div className="btn-group me-2" role="group">
            <button type="button" className="btn btn-primary" onClick={_saveAsPng}>
              Export Image
            </button>
          </div>
          <div className="btn-group me-2" role="group">
            <button
              className="btn btn-primary dropdown-toggle"
              type="button"
              data-bs-toggle="dropdown"
              aria-expanded="false"
            >
              Export Html
            </button>
            <ul className="dropdown-menu">
              <li>
                <a className="dropdown-item" href={hrefHtml}>
                  with Variables Counts
                </a>
              </li>
              <li>
                <a
                  className="dropdown-item"
                  href={hrefHtmlVariableNames}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  with Variables Names
                </a>
              </li>
            </ul>
          </div>
        </div>
      </div>
    );
  }
}

ToolBar.propTypes = {
  api: PropTypes.object.isRequired,
  db: PropTypes.object.isRequired,
  mdaId: PropTypes.number.isRequired,
};

export default ToolBar;
